# lynks-server

Kotlin/Ktor backend for Lynks. This file is how to change it; `README.md` is how to
run and deploy it.

## Build & Test Commands

```bash
./gradlew build              # Full build + unit tests
./gradlew test               # Unit tests only
./gradlew testIntegration    # Integration tests (REST API tests via Rest Assured)
./gradlew run                # Run the application (default port 8080)
./gradlew shadowJar          # Fat jar for deployment
```

Run a single test class:
```bash
./gradlew test --tests "lynks.notify.NotifyServiceTest"
```

Run a single integration test:
```bash
./gradlew testIntegration --tests "lynks.endpoint.LinkEndpointTest"
```

Tests set `CONFIG_MODE=TEST` and use a PostgreSQL Testcontainers instance, so
**they need a running Docker daemon**. Without one, every database-backed test
fails and only the pure unit tests are meaningful. `Environment` reads its config
once, so `TestDatabaseSession` points it at the container when the JUnit session
opens; configure it any later and a test that touched `Environment` first leaves
every database test on `localhost:5432`.

The integration suite starts the API on `server.port`, 8080 by default, so it fails
with `BindException: Address already in use` while a dev server is running.

## Architecture

**Lynks** is a self-hosted link/note manager built with **Kotlin 2.4 + Ktor 3.6 + Exposed ORM**.

### Core Patterns

- **No DI framework** - hand-rolled `ServiceProvider` (service locator) in `lynks.common.inject`. All services registered in `Main.kt` in dependency order via `register()`, retrieved via `get<T>()`.
- **Module structure**: Each feature domain is a package under `lynks.*` with `*Service.kt` (business logic), `*Endpoint.kt` (Ktor route extensions), and optionally `*Worker.kt` (background processing).
- **Endpoint wiring**: Route extension functions (e.g., `fun Route.link(linkService: LinkService)`) registered in `Main.kt` under `protectedRoutes()` / `unprotectedRoutes()`. All routes served under `Environment.server.rootPath` (default `/api`).
- **Background workers**: Coroutine `Channel`-based workers managed by `WorkerRegistry`. Typed `accept*Work()` methods send work items to channels with `trySend`, so the actor channels are unbounded; a rendezvous channel silently drops work whenever the actor is busy.
- **Request validation**: `InvalidModelException` maps to 400, as does Ktor's `BadRequestException` from a malformed `call.receive` body. Parse query and path values with `pageRequest()` and `versionParameter()` rather than `toInt()`, which would surface as a 500.
- **Value classes for IDs**: Typed ID wrappers (e.g., `EntryId`, `CommentId`) defined in `lynks.common.Ids.kt`.

### Users and ownership

- Every piece of data belongs to exactly one user and is never shared. `entries`,
  `entry_versions`, `groups`, `notifications` and `digests` carry `user_id`;
  comments, resources, reminders, refs and audits are owned through their entry.
- Every endpoint gets the caller from `call.userId()` and passes it as the first
  argument to the service. Never trust a user id from a request body or path.
- `EntryRepository.baseQuery(userId)` is the only way to start an entry query, so
  new repository methods are scoped by construction. Anything owned through an
  entry joins `Entries` on `user_id` or checks `EntryOwnership.isOwner` first.
- Writes that process markdown check ownership before processing, because
  processing moves pasted images into the entry and resolves `@id` mentions.
- A request for another user's data answers 404, exactly as if it did not exist.
- Background work runs as the entry's owner: worker requests and tasks carry a
  `userId` rather than looking one up.
- Pasted images live in `temp/uploads/<userId>/` and are served only to that user
  by the `temp/uploads/{name}` route; the static `temp` route excludes them.
- Tests own their data as `TEST_USER`, created before each test, and use
  `OTHER_USER` for isolation checks (`UserIsolationTest`, `UserIsolationEndpointTest`).
- There is no self-registration: apart from the default user, accounts come only from
  `scripts/manage_users.py`, which creates, activates, deactivates, resets, signs out,
  unlinks and deletes users. Its password rules mirror `lynks.user.Credentials`, and
  it writes `user_profiles` and `user_sessions` directly.

### Authentication

Everything lives in `lynks.auth`; `docs/design/sso.md` is the design and its reasoning.

- The `auth_session` provider is always installed. With auth enabled it looks the
  session token up in `user_sessions` joined to an activated user on every request,
  so deactivating a user locks them out at once. With auth disabled it authenticates
  every request as `auth.defaultUserName`, which `UserService.ensureDefaultUser`
  creates at startup.
- Sessions store only the SHA-256 of the cookie token. Every login creates a new one
  and deletes the one the browser already held. `last_seen` and the idle expiry move
  at most every 5 minutes and the idle expiry is capped at the absolute one, so
  `expires_at` alone decides liveness. Ktor's `Sessions` plugin is not used.
- `XForwardedHeaders` uses the last proxy entry, the address the proxy appends, so the
  address recorded on a session cannot be forged by the client.
- Cookies are `__Host-` prefixed in PROD, so no sibling subdomain can set them, and
  `SameSite=Lax`. `AuthCookies` sets and expires them with identical attributes,
  since browsers ignore a `__Host-` cookie without `Secure`.
- `CrossSiteGuard` answers 403 to any write whose `Sec-Fetch-Site` is present and not
  `same-origin`, because `SameSite` treats sibling subdomains as the same site.
- The Android app holds the same kind of session as a bearer token. A request with an
  `Authorization: Bearer` header is authenticated by it alone and the cookie is ignored.
  The app's WebView is always cross-site, so `CrossSiteGuard` passes a write with a
  bearer token and no session cookie; one with both is still checked, because `/login`
  sets the cookie. It signs in through `POST /auth/app/login` and `POST /auth/oidc/exchange`, which set
  no cookie and so are exempt too (`APP_SIGN_IN_PATHS`).
- `AppCors` allows only the Capacitor origins, and never credentials. Any other origin
  gets no CORS headers rather than a 403, since same-origin writes carry an `Origin` too.
- An app SSO login carries a PKCE `challenge`. Its state is prefixed `app-`, and the
  callback answers a failure to the app or the login page by the query `state`, not the
  cookie, which a login started elsewhere in the same browser may have replaced. Every app outcome is a page linking to
  `net.ryanh.lynks://sso`, with a one-time code from `SsoHandoffs` (in memory, 2 minutes,
  spent by any redeem attempt) that only the matching verifier redeems.
- Single sign-on is optional (`auth.oidc`). A pending login lives only in the
  `lynks_oidc` cookie (`PendingLogin`), so starting one keeps nothing on the server,
  and the callback needs the query `state` to match it. The first sign in links the
  user whose username equals the provider's `preferred_username`; after that only
  `user_profiles.oidc_subject` counts, and no user is ever created from it.
- The callback is a browser navigation, so every outcome, failures included, is a
  redirect with an `sso` code for the UI to explain (or the app page above), never a
  JSON error.
- `installAuth`, `authUnprotected` and `authProtected` take their config and services
  as parameters rather than reading `Environment`, so `AuthEndpointTest` can run them
  with auth and SSO enabled against a WireMock provider while the rest of the
  integration suite runs with auth disabled.

### Entry Type Hierarchy

Core domain type `Entry` with subtypes: `Link`, `Note`, `Snippet`, `File` - each with its own service and endpoint. Shared logic in `EntryService` and `EntryAuditService`.

Every versioned update is copied into `entry_versions` by a database trigger.
`POST /{type}/{id}/revert/{version}` replays an old version through that type's
normal update (`EntryRepository.revert` + `toNewEntry`), so it becomes a new
version rather than rewriting history. Tags and collections are not versioned, so a
revert keeps the current ones. A link revert only rescrapes if the URL differs.

### Resources

- Files live under `resource.resourceBasePath`; `resource.resourceTempPath` sits inside
  it by default and holds pasted uploads, suggestion previews and scrapes in flight.
  `OrphanResourceCleanupWorker` must skip it and anything younger than a day, because
  those files have no resource record yet.
- Resource and `/temp` responses carry `Content-Security-Policy: sandbox`, since
  scraped pages and uploads are untrusted but share the app's origin. PDFs are
  exempt because browsers will not run their PDF viewer inside a sandbox.

### Notifications, reminders and the digest

- `NotificationMethod` is `PUSH` or `JOLT`. Every notification is stored and the UI
  polls for it, which is all `PUSH` means; `JOLT` also posts to jolt's inbound
  channel via `JoltClient`. There is no websocket. Lynks sends no email and has no
  Pushover client.
- Jolt is optional. `external.joltHost` is the server, but each user sets their own
  inbound channel token with `PUT /user/jolt`, so one user's reminders never reach
  another's channel. With either missing, a `JOLT` reminder logs a warning and does
  nothing. The token is never returned by the API, only `joltConfigured`.
- A recurring reminder's `spec` column holds a JSON `Schedule` (`lynks.reminder.Schedule`):
  `interval` (every N minutes or hours, optionally within a daily window) or `calendar`
  (a time on chosen weekdays, nth weekdays, month days and months). Intervals align to
  the clock from the window start or midnight, not to when the reminder was created, and
  everything is computed in the reminder's `tz`. An adhoc reminder's `spec` is epoch millis.
- The digest is a page, not an email. `UnreadLinkDigestWorker` regenerates it
  weekly into the `digests` table; `Users.digest` only gates the notification.

### Database

- **Exposed DSL** for table definitions and queries (not DAO)
- **Flyway migrations** as Kotlin classes in `lynks.db.migration`
- **PostgreSQL** only
- **HikariCP** connection pool on its defaults (10 connections, the driver's READ COMMITTED isolation)
- Indexes follow the queries: owner or parent column first, then the sort column, so a
  page is an ordered index walk. Every foreign key that cascades has an index on its
  column. The title index uses `text_pattern_ops` because `LIKE 'x%'` cannot use a
  plain btree under the `en_US.utf8` collation.

### Configuration

`Environment` singleton loads config layers via Konf, later layers winning:
1. `default.json` (classpath) → mode-specific JSON (`dev.json`/`test.json`/`prod.json`) → optional `config/lynks.config.json` (`config/lynks-TEST.config.json` in test mode) → optional `lynks.config.json` or the `CONFIG_FILE` system property → env vars → system properties.
Mode set by `CONFIG_MODE` system property.

`config/lynks.schema.json` documents every key and has to be updated alongside `Environment`.
`server.host` defaults to `127.0.0.1` since the TLS terminating proxy is the only client in production.
`dev.json` binds `0.0.0.0` instead, which Java makes dual stack: Vite proxies to
`localhost`, which resolves to `::1` first, and on Windows the IPv4 loopback resets
concurrent proxied requests, so an IPv4-only API shows up as intermittent 502s.

`WebResourceRetriever` masks `external.youtubeApiKey` and any jolt token in logged
URLs, because the key rides in a query string and the token in a path.

### Testing Conventions

- **Unit tests** (`src/test/`): Mockk for mocking, AssertJ for assertions
- **Integration tests** (`src/testIntegration/`): Full Ktor server + Rest Assured HTTP calls + WireMock for external stubs. `DatabaseFactory.resetAll()` truncates tables between tests.

### Key Utilities

- `lynks.util.JsonMapper.defaultMapper` - shared Jackson ObjectMapper
- `loggerFor<T>()` - SLF4J logger factory utility

## Deployment

The API is a systemd service running the shadow jar, not a container. Only
Postgres (`compose.yaml` here) and the scraper (its own repo) run in Docker; the
VPS nginx serves the UI's `dist/` and proxies `/api` to `127.0.0.1:8080`.

- `./gradlew shadowJar` -> `build/libs/lynks-server-<version>-all.jar`
- `config/lynks-server.service` and `config/nginx.conf` are the deployment templates.
  `scripts/backup_lynks.sh` is the backup, and nothing in the repo schedules it
- The install lives at `/home/lynks/lynks`, the layout `backup_lynks.sh` assumes, so the
  unit uses `ProtectHome=read-only` with `media/` as the one writable path
- `CONFIG_MODE` is read via `System.getProperty`, so it must be `-DCONFIG_MODE=prod`
- The scraper mounts the media directory at the same absolute path the API uses,
  because the API sends absolute target paths
