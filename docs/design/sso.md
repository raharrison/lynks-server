# Design: Sessions and single sign-on

Scope: `lynks-server` and `lynks-ui`. Any OpenID Connect provider meeting section 9
will do; the one in use is a shared Authelia, which its own `auth` project sets up and
documents.

## 1. Summary

Lynks offers an optional "Sign in with SSO" login backed by any OpenID Connect
provider, deployed against Authelia. Lynks stays the owner of its users: accounts,
the default user, passwords and TOTP work with or without SSO. SSO is a second way
of proving who you are that ends in the same lynks session.

Sessions are held in Postgres, so they survive restarts, expire, and can be listed
and revoked.

## 2. Goals and non-goals

Goals:

- Sign in with the same credentials as the other self-hosted apps, while lynks
  keeps its own users and data.
- Password login and the configured default user stay as the fallback, so an
  outage or misconfiguration at the provider never locks you out.
- A lynks account is tied to a provider identity by matching usernames once, on the
  first SSO sign in, and by the provider's stable `sub` after that.
- Provider-agnostic: nothing Authelia-specific in code, only in configuration.

Non-goals:

- Creating lynks accounts from SSO logins, or self-registration of any kind. Accounts
  come from the default user or `manage_users.py`.
- Linking or unlinking from the UI. The admin controls the usernames on both sides,
  and `manage_users.py unlink-sso` clears a link.
- Single logout. Logging out of lynks does not log out of the provider and vice versa.
- Authorisation from provider claims (groups, roles). Whether someone may use lynks
  at all is the provider's access policy; what they can do in lynks is lynks' business.
- API tokens for scripts. Nothing needs them yet.

## 3. Overview

```
                    +-----------------------------+
 browser ---------> | nginx lynks.mydomain.com    |
    |               |  /      -> UI dist/         |
    |               |  /api   -> 127.0.0.1:8080   |
    |               +-----------------------------+
    |                              |
    |                   lynks-server (OIDC client, confidential)
    |                              |  discovery, token, userinfo, JWKS (HTTPS)
    |                              v
    +-------------------> auth.mydomain.com (Authelia, OIDC provider)
```

Lynks is a confidential client using the authorization code flow with PKCE. The
server does the whole exchange; tokens from the provider never reach the browser
and are thrown away once the user is resolved. The only thing the browser ever
holds is the lynks session cookie.

All of it lives in `lynks.auth`.

## 4. Sessions

### 4.1 Storage

Sessions live in the `user_sessions` table. Ktor's `Sessions` plugin is not used; a
small purpose-built provider is easier to read and test, and needs no signing or
encryption keys.

- On login the server generates a 256-bit random token, sets it as the cookie value,
  and stores only its SHA-256 hash. A database leak therefore yields no usable
  sessions.
- Each request hashes the cookie value and runs one query joining `user_sessions`
  to `user_profiles` on an unexpired session and an activated user.

### 4.2 Lifetime

- Idle timeout `auth.session.idleDays` (default 30) and absolute lifetime
  `auth.session.maxDays` (default 90), which must be at least the idle timeout.
- `last_seen` and the idle expiry move at most once every 5 minutes per session, so
  reads do not turn into a write per request. The idle expiry is capped at the
  absolute one, so `expires_at` alone decides whether a session is live.
- `SessionCleanupWorker` deletes expired rows at startup and daily after.

### 4.3 Cookie

| Attribute | Value | Why |
|---|---|---|
| Name | `__Host-lynks_session` in PROD, `lynks_session` otherwise | The `__Host-` prefix stops any sibling subdomain setting or overwriting it, which matters once several apps share `mydomain.com`. It requires `Secure`, so it cannot be used over plain http in dev. |
| `HttpOnly` | yes | |
| `Secure` | PROD only | |
| `SameSite` | `Lax` | The SSO callback is a top-level navigation, which `Lax` allows. |
| `Path` | `/` | Required by `__Host-`. |
| `Max-Age` | `auth.session.maxDays` | The server enforces expiry regardless. |

Cookies are expired with the same attributes they were set with, because browsers
ignore a `__Host-` cookie without `Secure`.

### 4.4 Behaviour

- Every login, password or SSO, creates a new session and deletes any session the
  browser was already holding. There is no way to adopt an existing id, so session
  fixation is not possible.
- `POST /logout` deletes the session row and expires the cookie.
- Changing the password revokes every other session of that user.
- Deactivating or deleting a user ends their sessions at once: the first through
  the per-request join, the second through `ON DELETE CASCADE`.
- With `auth.enabled` false every request is the default user and no sessions exist.
- A session records its user agent and client address for the session list. The
  address is the last `X-Forwarded-For` entry, the one the proxy appends, since earlier
  entries come from the client.

### 4.5 Cross-site request protection

`SameSite=Lax` does not help against a sibling subdomain, since
`xyz.mydomain.com` is the same *site* as `lynks.mydomain.com`. A compromised
sibling app could otherwise send credentialed requests to lynks. The API rejects
state-changing requests (`POST`, `PUT`, `PATCH`, `DELETE`) with 403 when
`Sec-Fetch-Site` is present and is not `same-origin`. Browsers always send it;
non-browser clients don't, and are unaffected. The UI and API share an origin, so
the UI is never affected either.

## 5. OpenID Connect login

### 5.1 Library

`com.nimbusds:oauth2-oidc-sdk`. It provides discovery, PKCE, the token and userinfo
requests, and `IDTokenValidator`, which fetches and caches the JWKS, follows key
rotation and checks signature, `iss`, `aud`, `exp`, `iat` and `nonce`. Only the
asymmetric signing algorithms the provider advertises are accepted. Its HTTP calls
block, so they run on `Dispatchers.IO` with 5 second connect and read timeouts.

Ktor's `oauth` provider was rejected. It covers the redirect and code exchange but
not id_token validation, and would add `ktor-client` for less than Nimbus does.

### 5.2 Provider metadata

`OidcService` fetches `{issuer}/.well-known/openid-configuration` on first use and
caches it; the metadata's `issuer` must equal the configured one exactly. Lynks
therefore starts and serves password login normally while the provider is down.
After a failed discovery it waits 30 seconds before trying again, so requests
fail fast with `sso=unavailable` rather than each queueing for a full timeout.

### 5.3 Pending logins

Between the redirect out and the callback, lynks has to remember `state`, `nonce`,
the PKCE verifier and where to send the user afterwards. All four live in the
browser's own state cookie (`__Host-lynks_oidc` in PROD, `lynks_oidc` otherwise,
`HttpOnly`, `Lax`, `Path=/`, 10 minutes), so starting a login keeps nothing on the
server and there is no table or map for anyone to flood. `PendingLogin` encodes it
as four dot-separated base64url fields.

The callback requires the query `state` to match the cookie's. That binds the
callback to the browser that started it: otherwise an attacker could start a login
with their own provider account and hand the callback URL to a victim, logging the
victim in as the attacker (login CSRF). The cookie needs no signature, since only
that browser can set it and altering it can only spoil its own login; the `__Host-`
prefix stops a sibling subdomain planting one. Outside PROD there is no prefix, so
the callback sanitises the cookie's `returnTo` again rather than trusting it. The
cookie is cleared on the callback, and the provider accepts each code once, so a
callback cannot be replayed.

One consequence: starting a second SSO login in another tab replaces the cookie, so
the first tab's callback fails with `sso=expired`.

### 5.4 Flow

```
GET /api/auth/oidc/login?returnTo=/entries/abc
  1. 404 if SSO is disabled.
  2. Sanitise returnTo (5.7).
  3. Generate state and nonce (256-bit) and a PKCE verifier (S256).
  4. Put all of it and returnTo in the state cookie.
  5. 302 to the authorization endpoint:
       response_type=code, client_id, redirect_uri, scope=openid profile,
       state, nonce, code_challenge, code_challenge_method=S256

GET /api/auth/oidc/callback?code=..&state=..        (or ?error=..&state=..)
  1. Clear the state cookie. The query state must match the one in it.
     Otherwise -> expired.
  2. error=access_denied -> denied. Any other error -> failed.
  3. Exchange the code at the token endpoint (client_secret_basic + code_verifier).
  4. Validate the id_token (5.1). Any failure -> failed, reason logged.
  5. Resolve the user from `sub` (6).
  6. Create a session (method oidc), 302 to returnTo.
```

Every outcome is a redirect, never an error page, because the callback is a browser
navigation; even a database failure while resolving the user ends in `sso=failed`.
Failures go to `/login?sso=<code>`. Tokens, codes and verifiers are never logged,
and the provider's `error` value is logged only after stripping it to a short run
of word characters.

| Code | Meaning |
|---|---|
| `expired` | No matching state cookie: too old, replayed, or started in another browser or tab |
| `denied` | The provider refused, or the linked user is deactivated |
| `failed` | Token exchange or validation failed |
| `unavailable` | Provider discovery failed |
| `unlinked` | The identity is valid but no lynks user is linked to it or matches its username |

### 5.5 Scopes and claims

Only `openid profile` is requested. Identity comes from the id_token's `sub`, which
the provider keeps stable per user. A `sub` longer than the 255 characters the column
holds is refused.

`preferred_username` is needed only on an identity's first sign in (6), and is
fetched from the userinfo endpoint with the access token, since providers such as
Authelia keep the id token to a minimum. A userinfo response whose `sub` differs from
the id token's is ignored.

### 5.6 Password login and two-factor

`auth.passwordLoginEnabled` (default true). When false, `POST /login` answers 403
and the UI shows only the SSO button. Switching it back and restarting is the
break-glass path if the provider is lost.

Lynks TOTP applies to password login only. SSO logins get whatever the provider's
policy demands, so requiring two factors for lynks is the provider's job.

### 5.7 returnTo

Accepted only if it starts with `/`, does not start with `//` or `/\`, is printable
ASCII without backslashes (it ends up in a `Location` header, and the UI always sends
percent-encoded urls), is at most 2048 characters, and is neither under
`/api` nor the login page. Those last checks run on the percent-decoded path, which
must also have no `.` or `..` segments, since proxies decode before matching `/api`
and browsers resolve dot segments. Anything else becomes `/`. The server applies this to
SSO sign in, and `lynks-ui`'s `utils/returnTo.ts` applies the same rules to password
sign in, so the two must change together.

## 6. Linking a lynks account to a provider identity

`user_profiles.oidc_subject` holds the linked `sub`, unique and nullable. There is
one provider per deployment, so the subject alone is the key; supporting several
issuers would mean adding an issuer column beside it.

### 6.1 Resolving a sign in

```
sub linked to an activated user      -> sign in as that user
sub linked to a deactivated user     -> denied
sub not linked:
  userinfo preferred_username
  exactly matches an activated user
  with no link                       -> link, sign in, log it
  otherwise                          -> unlinked
```

### 6.2 Why username matching is enough

Providers, Authelia among them, warn that `preferred_username` is neither unique
nor stable, and it is safe here only because:

- it is used once, to set `oidc_subject`, after which only `sub` counts, so renaming
  either side later changes nothing;
- it never overrides an existing link;
- the match is exact and case-sensitive, like lynks usernames;
- whoever runs the provider also creates every lynks account with `manage_users.py`, and
  there is no self-registration that could claim a username before its owner's
  first SSO sign in.

There is no link or unlink in the UI. Linking needs no action, and a session cannot
be used to attach a different identity to an account. `manage_users.py unlink-sso`
clears a link, and the next SSO sign in links by username again.

### 6.3 Losing the provider's data

If the provider's storage is lost, it issues new `sub` values and every link stops
matching. Clear the old links with `manage_users.py unlink-sso` and each user
relinks by username on their next SSO sign in.

## 7. API

All paths are under `/api`.

| Method | Path | Auth | Purpose |
|---|---|---|---|
| GET | `/auth/config` | none | `{ passwordLogin: boolean, sso: { label: string } \| null }` |
| POST | `/login` | none | Password sign in; 403 when password login is disabled |
| POST | `/logout` | none | Deletes the session and expires the cookie, or deletes the bearer token's session |
| POST | `/auth/app/login` | none | The app's password sign in: `{ result, token }`, no cookie (12) |
| GET | `/auth/oidc/login` | none | Start SSO sign in, 302 to provider (5.4); `challenge` for the app (12) |
| GET | `/auth/oidc/callback` | none | Provider redirect target (5.4) |
| POST | `/auth/oidc/exchange` | none | Redeem the app's handoff code: `{ code, verifier }` to `{ token }` (12) |
| GET | `/user/sessions` | session | List own live sessions, most recently active first |
| DELETE | `/user/sessions/{id}` | session | Revoke one own session; another user's id answers 404 |
| DELETE | `/user/sessions` | session | Revoke all own sessions except the current one |
| POST | `/user/changePassword` | session | Also revokes the user's other sessions |

The subject is never returned. A session:

```json
{ "id": "a1b2c3", "method": "oidc", "created": "...", "lastSeen": "...",
  "userAgent": "Mozilla/5.0 ...", "ip": "203.0.113.4", "current": true }
```

`id` is a public handle separate from the token, so listing sessions never exposes
anything usable. `method` is `password` or `oidc`, lowercased like every enum.

## 8. Data model and configuration

`user_profiles.oidc_subject`: `varchar(255)`, nullable, unique.

`user_sessions`:

| Column | Type | Notes |
|---|---|---|
| `id` | `varchar(16)` PK | Public handle |
| `token_hash` | `char(64)` unique | Hex SHA-256 of the cookie value |
| `user_id` | FK `user_profiles`, cascade, indexed | |
| `method` | `varchar(16)` | `PASSWORD` or `OIDC` |
| `created`, `last_seen` | timestamptz | |
| `expires_at` | timestamptz | Idle expiry, slides, capped at `max_expires_at` |
| `max_expires_at` | timestamptz | Absolute expiry, fixed |
| `user_agent` | `varchar(255)` null | Truncated |
| `ip` | `varchar(45)` null | |

Configuration, documented in `config/lynks.schema.json`:

```json
"auth": {
    "enabled": true,
    "passwordLoginEnabled": true,
    "defaultUserName": "user",
    "defaultUserPassword": null,
    "session": { "idleDays": 30, "maxDays": 90 },
    "oidc": {
        "enabled": false,
        "issuer": "https://auth.mydomain.com",
        "clientId": "lynks",
        "clientSecret": null,
        "redirectUri": "https://lynks.mydomain.com/api/auth/oidc/callback",
        "label": "Sign in with SSO"
    }
}
```

`redirectUri` is configured rather than derived from request headers, so a spoofed
`Host` or `X-Forwarded-Host` cannot change it. Startup fails when:

- password login and SSO are both off, since nobody could sign in;
- SSO is on without `auth.enabled`, or without an http(s) `issuer` and `redirectUri`,
  a `clientId` and a `clientSecret`;
- the session lifetimes are not positive, or `maxDays` is below `idleDays`.

`clientSecret` goes in the host's `lynks.config.json`, which already holds the
database password and is readable only by the `lynks` user.

## 9. Provider requirements

What lynks needs from the provider, which is all configuration on its side:

- Discovery at `{issuer}/.well-known/openid-configuration`, reachable over HTTPS from
  the server, with an `issuer` equal to the configured one.
- A confidential client for lynks using the authorization code flow, PKCE with
  `S256`, and `client_secret_basic` at the token endpoint.
- The redirect uri registered exactly as `auth.oidc.redirectUri`.
- The `openid` and `profile` scopes, a stable `sub`, and `preferred_username` from
  userinfo.
- Id tokens signed with an asymmetric algorithm published in its JWKS.
- An access policy deciding who may use lynks at all, and whether they need two
  factors. Lynks trusts any identity the provider signs in.
- No consent screen, or an implicit one, since it adds nothing when every app is
  your own.

## 10. Deployment

- `config/nginx.conf` rate-limits `/api/login` per client, since password login has
  no limit of its own. Starting SSO keeps nothing on the server, so it needs none.
- The server needs outbound HTTPS to the provider and nothing else new.
- `scripts/manage_users.py` lists whether each user is linked and how many live
  sessions they have, and has `unlink-sso` and `revoke-sessions`. `set-password`
  also signs the user out everywhere.

## 11. UI

- The login page reads `/auth/config`. With SSO configured it shows a button with
  the configured label, a plain link to `/api/auth/oidc/login`, carrying `returnTo`.
  The password form is hidden when password login is disabled, and kept if the
  config cannot be loaded, since it is the way in when the provider is broken.
- Being sent to login from another page carries `?returnTo=`, and signing in by
  either method lands back there.
- Each `sso` code on the login page has its own message.
- Settings > Security has an Active Sessions card listing each session with its
  browser and system, method, address and last activity, with per-session sign out
  and "Sign out other sessions". There is no SSO card, since linking needs no action.

## 12. The Android app

`lynks-ui` also ships as a Capacitor app. Its WebView runs on `https://localhost` and
reaches whichever server the user enters, so it cannot hold the HttpOnly cookie:
every request it makes is cross-site, and `SameSite=Lax` would keep the cookie off
them anyway.

- **Same sessions, held as a bearer token.** The app's sign in creates an ordinary
  `user_sessions` row and returns its token in the body. The app sends it as
  `Authorization: Bearer`, and the provider reads it before the cookie. A request with
  the header is authenticated by it alone, so a cookie riding along never counts.
  Listing, revoking, deactivation and expiry all behave as for a browser.
- **Cross-site protection.** `CrossSiteGuard` lets a write through when it carries a
  bearer token, which no other site holds, and no session cookie, which the app never
  sends; a forged request would carry the cookie, and `/login` sets one. It also lets
  through the two app sign in endpoints,
  which read and set no cookie, so a cross-site caller can only sign in as whoever it
  proves to be. `POST /logout` with a token deletes that session and leaves any cookie
  alone.
- **CORS.** `AppCors` answers for `https://localhost` and `capacitor://localhost`
  only, allowing `Authorization` and `Content-Type` and never credentials. Any other
  origin gets no CORS headers, not a 403: the browser UI sends an `Origin` on its own
  same-origin writes.
- **Password sign in.** `POST /auth/app/login` takes the same body as `/login` and
  answers `{ result, token }`, `token` set only on success. nginx rate-limits it with
  `/login`.
- **Single sign-on** follows RFC 8252. The app makes a PKCE verifier, keeps it, and
  opens `/auth/oidc/login?challenge=<S256 of it>` in a browser tab. The pending login
  cookie carries the challenge as a fifth field, and the state is prefixed `app-`. A
  failed callback answers the app or the login page by the query `state` rather than the
  cookie, which a login started elsewhere in the same browser may have replaced. On
  success the callback issues a one-time code and answers with a page that opens
  `net.ryanh.lynks://sso?code=...`, with a link as well because a browser may refuse to
  open an app without a tap. Failures go to `net.ryanh.lynks://sso?error=<code>`, with
  the codes of 5.4. The app posts the code and its verifier to `/auth/oidc/exchange`
  for a session token. Another app claiming the url scheme gets a code it cannot
  redeem without the verifier.
- **Handoff codes** (`SsoHandoffs`) live in memory, keyed by their SHA-256, for two
  minutes. Any redeem attempt spends the code, so a wrong verifier cannot be retried.
  A restart loses them, which costs a retry.
- **Resources.** Relative `/api/...` urls in images, video and iframes cannot carry
  the token, so the app forwards the WebView's own GETs under `/api/` to the server
  with it (`ApiProxy.java` in `lynks-ui`). Nothing on the server changes for that.
