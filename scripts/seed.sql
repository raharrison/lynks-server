-- =============================================================================
-- Lynks seed data
-- Run against a fresh database after migrations have been applied.
-- All IDs are varchar(16); IDs here are short descriptive strings well within
-- that limit. The audit trigger on entries auto-populates entry_versions.
-- Everything belongs to the first user created, normally auth.defaultUserName,
-- so start the API once before running this.
-- =============================================================================

CREATE FUNCTION pg_temp.seed_user() RETURNS varchar AS $$
    SELECT id FROM user_profiles ORDER BY date_created LIMIT 1
$$ LANGUAGE sql;

-- -----------------------------------------------------------------------------
-- GROUPS - Tags (top-level)
-- -----------------------------------------------------------------------------
INSERT INTO groups (user_id, id, type, name, parent_id, date_created, date_updated) VALUES
  (pg_temp.seed_user(), 'prog',       'TAG', 'programming',  NULL, '2024-01-10 09:00:00+00', '2024-01-10 09:00:00+00'),
  (pg_temp.seed_user(), 'devops',     'TAG', 'devops',       NULL, '2024-01-10 09:00:00+00', '2024-01-10 09:00:00+00'),
  (pg_temp.seed_user(), 'security',   'TAG', 'security',     NULL, '2024-01-10 09:00:00+00', '2024-01-10 09:00:00+00'),
  (pg_temp.seed_user(), 'arch',       'TAG', 'architecture', NULL, '2024-01-10 09:00:00+00', '2024-01-10 09:00:00+00'),
  (pg_temp.seed_user(), 'databases',  'TAG', 'databases',    NULL, '2024-01-10 09:00:00+00', '2024-01-10 09:00:00+00'),
  (pg_temp.seed_user(), 'webdev',     'TAG', 'webdev',       NULL, '2024-01-10 09:00:00+00', '2024-01-10 09:00:00+00'),
  (pg_temp.seed_user(), 'aiml',       'TAG', 'ai-ml',        NULL, '2024-01-10 09:00:00+00', '2024-01-10 09:00:00+00'),
  (pg_temp.seed_user(), 'tools',      'TAG', 'tools',        NULL, '2024-01-10 09:00:00+00', '2024-01-10 09:00:00+00'),
  (pg_temp.seed_user(), 'reading',    'TAG', 'reading',      NULL, '2024-01-10 09:00:00+00', '2024-01-10 09:00:00+00'),
  (pg_temp.seed_user(), 'oss',        'TAG', 'open-source',  NULL, '2024-01-10 09:00:00+00', '2024-01-10 09:00:00+00');

-- Tags - children of 'prog'
INSERT INTO groups (user_id, id, type, name, parent_id, date_created, date_updated) VALUES
  (pg_temp.seed_user(), 'python',     'TAG', 'python',      'prog', '2024-01-10 09:05:00+00', '2024-01-10 09:05:00+00'),
  (pg_temp.seed_user(), 'javascript', 'TAG', 'javascript',  'prog', '2024-01-10 09:05:00+00', '2024-01-10 09:05:00+00'),
  (pg_temp.seed_user(), 'rust',       'TAG', 'rust',        'prog', '2024-01-10 09:05:00+00', '2024-01-10 09:05:00+00'),
  (pg_temp.seed_user(), 'kotlin',     'TAG', 'kotlin',      'prog', '2024-01-10 09:05:00+00', '2024-01-10 09:05:00+00');

-- Tags - children of 'devops'
INSERT INTO groups (user_id, id, type, name, parent_id, date_created, date_updated) VALUES
  (pg_temp.seed_user(), 'docker',     'TAG', 'docker',      'devops', '2024-01-10 09:06:00+00', '2024-01-10 09:06:00+00'),
  (pg_temp.seed_user(), 'kubernetes', 'TAG', 'kubernetes',  'devops', '2024-01-10 09:06:00+00', '2024-01-10 09:06:00+00');

-- -----------------------------------------------------------------------------
-- GROUPS - Collections (hierarchical)
-- -----------------------------------------------------------------------------
INSERT INTO groups (user_id, id, type, name, parent_id, date_created, date_updated) VALUES
  (pg_temp.seed_user(), 'work',       'COLLECTION', 'Work',     NULL, '2024-01-10 09:10:00+00', '2024-01-10 09:10:00+00'),
  (pg_temp.seed_user(), 'personal',   'COLLECTION', 'Personal', NULL, '2024-01-10 09:10:00+00', '2024-01-10 09:10:00+00'),
  (pg_temp.seed_user(), 'research',   'COLLECTION', 'Research', NULL, '2024-01-10 09:10:00+00', '2024-01-10 09:10:00+00');

-- Children of 'work'
INSERT INTO groups (user_id, id, type, name, parent_id, date_created, date_updated) VALUES
  (pg_temp.seed_user(), 'projects',   'COLLECTION', 'Projects',  'work', '2024-01-10 09:11:00+00', '2024-01-10 09:11:00+00'),
  (pg_temp.seed_user(), 'reference',  'COLLECTION', 'Reference', 'work', '2024-01-10 09:11:00+00', '2024-01-10 09:11:00+00');

-- Children of 'personal'
INSERT INTO groups (user_id, id, type, name, parent_id, date_created, date_updated) VALUES
  (pg_temp.seed_user(), 'finance',    'COLLECTION', 'Finance',   'personal', '2024-01-10 09:12:00+00', '2024-01-10 09:12:00+00'),
  (pg_temp.seed_user(), 'health',     'COLLECTION', 'Health',    'personal', '2024-01-10 09:12:00+00', '2024-01-10 09:12:00+00');

-- Children of 'research'
INSERT INTO groups (user_id, id, type, name, parent_id, date_created, date_updated) VALUES
  (pg_temp.seed_user(), 'papers',     'COLLECTION', 'Papers',    'research', '2024-01-10 09:13:00+00', '2024-01-10 09:13:00+00'),
  (pg_temp.seed_user(), 'talks',      'COLLECTION', 'Talks',     'research', '2024-01-10 09:13:00+00', '2024-01-10 09:13:00+00');

-- -----------------------------------------------------------------------------
-- ENTRIES - Links
-- plain_content = URL, source = domain
-- -----------------------------------------------------------------------------
INSERT INTO entries (user_id, id, title, plain_content, content, source, type, date_created, date_updated, props, version, starred, read, thumbnail_id) VALUES

  (pg_temp.seed_user(), 'link-rust-book',
   'The Rust Programming Language',
   'https://doc.rust-lang.org/book/',
   NULL, 'doc.rust-lang.org', 'LINK',
   '2024-01-15 10:00:00+00', '2024-01-15 10:00:00+00',
   '{"attributes":{"dead":false},"tasks":[]}', 1, true, true, NULL),

  (pg_temp.seed_user(), 'link-k8s-docs',
   'Kubernetes Documentation',
   'https://kubernetes.io/docs/home/',
   NULL, 'kubernetes.io', 'LINK',
   '2024-01-16 11:00:00+00', '2024-01-16 11:00:00+00',
   '{"attributes":{"dead":false},"tasks":[]}', 1, false, true, NULL),

  (pg_temp.seed_user(), 'link-pg-docs',
   'PostgreSQL 16 Documentation',
   'https://www.postgresql.org/docs/16/index.html',
   NULL, 'postgresql.org', 'LINK',
   '2024-01-17 09:30:00+00', '2024-01-17 09:30:00+00',
   '{"attributes":{"dead":false},"tasks":[]}', 1, true, null, NULL),

  (pg_temp.seed_user(), 'link-htmx',
   'HTMX - High Power Tools for HTML',
   'https://htmx.org',
   NULL, 'htmx.org', 'LINK',
   '2024-01-18 14:00:00+00', '2024-01-18 14:00:00+00',
   '{"attributes":{"dead":false},"tasks":[]}', 1, false, false, NULL),

  (pg_temp.seed_user(), 'link-attention',
   'Attention Is All You Need',
   'https://arxiv.org/abs/1706.03762',
   NULL, 'arxiv.org', 'LINK',
   '2024-01-20 08:00:00+00', '2024-01-20 08:00:00+00',
   '{"attributes":{"dead":false},"tasks":[]}', 1, true, true, NULL),

  (pg_temp.seed_user(), 'link-docker-bp',
   'Docker Best Practices for Production',
   'https://docs.docker.com/develop/develop-images/dockerfile_best-practices/',
   NULL, 'docs.docker.com', 'LINK',
   '2024-01-22 10:30:00+00', '2024-01-22 10:30:00+00',
   '{"attributes":{"dead":false},"tasks":[]}', 1, false, true, NULL),

  (pg_temp.seed_user(), 'link-loki',
   'Grafana Loki - Like Prometheus, but for Logs',
   'https://grafana.com/oss/loki/',
   NULL, 'grafana.com', 'LINK',
   '2024-01-24 15:00:00+00', '2024-01-24 15:00:00+00',
   '{"attributes":{"dead":false},"tasks":[]}', 1, false, null, NULL),

  (pg_temp.seed_user(), 'link-owasp',
   'OWASP Top 10 Web Application Security Risks',
   'https://owasp.org/www-project-top-ten/',
   NULL, 'owasp.org', 'LINK',
   '2024-01-25 09:00:00+00', '2024-01-25 09:00:00+00',
   '{"attributes":{"dead":false},"tasks":[]}', 1, true, true, NULL),

  (pg_temp.seed_user(), 'link-ktor',
   'Ktor - Asynchronous Kotlin Web Framework',
   'https://ktor.io/docs/welcome.html',
   NULL, 'ktor.io', 'LINK',
   '2024-01-28 11:00:00+00', '2024-01-28 11:00:00+00',
   '{"attributes":{"dead":false},"tasks":[]}', 1, false, false, NULL),

  (pg_temp.seed_user(), 'link-antd',
   'Ant Design - React UI Component Library',
   'https://ant.design/components/overview/',
   NULL, 'ant.design', 'LINK',
   '2024-01-30 13:00:00+00', '2024-01-30 13:00:00+00',
   '{"attributes":{"dead":false},"tasks":[]}', 1, false, true, NULL),

  (pg_temp.seed_user(), 'link-pgvector',
   'pgvector - Vector Similarity Search for PostgreSQL',
   'https://github.com/pgvector/pgvector',
   NULL, 'github.com', 'LINK',
   '2024-02-02 10:00:00+00', '2024-02-02 10:00:00+00',
   '{"attributes":{"dead":false},"tasks":[]}', 1, true, null, NULL),

  (pg_temp.seed_user(), 'link-sysdesign',
   'System Design Primer',
   'https://github.com/donnemartin/system-design-primer',
   NULL, 'github.com', 'LINK',
   '2024-02-05 09:00:00+00', '2024-02-05 09:00:00+00',
   '{"attributes":{"dead":false},"tasks":[]}', 1, true, true, NULL);

-- -----------------------------------------------------------------------------
-- ENTRIES - Notes
-- plain_content = markdown source, content = rendered HTML
-- -----------------------------------------------------------------------------
INSERT INTO entries (user_id, id, title, plain_content, content, source, type, date_created, date_updated, props, version, starred, read, thumbnail_id) VALUES

  (pg_temp.seed_user(), 'note-docker-net',
   'Docker Networking Notes',
   E'# Docker Networking\n\nDocker has several networking modes:\n\n- **bridge** - default; containers on the same host can communicate\n- **host** - container shares the host network stack\n- **overlay** - spans multiple Docker hosts (Swarm/K8s)\n- **none** - no networking\n\n## Useful Commands\n\n```\ndocker network ls\ndocker network inspect bridge\ndocker network create my-net\n```\n\n## Tips\n\nAlways use named networks in production rather than relying on the default bridge. Use `--network` flag or `networks:` in compose files.',
   E'<h1>Docker Networking</h1><p>Docker has several networking modes:</p><ul><li><strong>bridge</strong> - default; containers on the same host can communicate</li><li><strong>host</strong> - container shares the host network stack</li><li><strong>overlay</strong> - spans multiple Docker hosts (Swarm/K8s)</li><li><strong>none</strong> - no networking</li></ul><h2>Useful Commands</h2><pre><code>docker network ls\ndocker network inspect bridge\ndocker network create my-net</code></pre><h2>Tips</h2><p>Always use named networks in production rather than relying on the default bridge.</p>',
   NULL, 'NOTE',
   '2024-01-18 10:00:00+00', '2024-01-18 10:00:00+00',
   NULL, 1, false, NULL, NULL),

  (pg_temp.seed_user(), 'note-pg-patterns',
   'Useful PostgreSQL Patterns',
   E'# Useful PostgreSQL Patterns\n\n## Upsert\n\n```sql\nINSERT INTO table (id, value)\nVALUES ($1, $2)\nON CONFLICT (id) DO UPDATE SET value = EXCLUDED.value;\n```\n\n## Window Functions\n\nRow number per group:\n\n```sql\nSELECT *, ROW_NUMBER() OVER (PARTITION BY category ORDER BY date DESC) AS rn\nFROM events;\n```\n\n## JSONB Queries\n\n```sql\nSELECT * FROM entries\nWHERE props->''attributes''->>''dead'' = ''false'';\n```\n\n## Partial Indexes\n\n```sql\nCREATE INDEX active_links_idx ON entries (date_updated)\nWHERE type = ''LINK'';\n```',
   E'<h1>Useful PostgreSQL Patterns</h1><h2>Upsert</h2><pre><code class="language-sql">INSERT INTO table (id, value) VALUES ($1, $2)\nON CONFLICT (id) DO UPDATE SET value = EXCLUDED.value;</code></pre><h2>Window Functions</h2><pre><code class="language-sql">SELECT *, ROW_NUMBER() OVER (PARTITION BY category ORDER BY date DESC) AS rn FROM events;</code></pre><h2>JSONB Queries</h2><pre><code class="language-sql">SELECT * FROM entries WHERE props->''attributes''->>''dead'' = ''false'';</code></pre><h2>Partial Indexes</h2><pre><code class="language-sql">CREATE INDEX active_links_idx ON entries (date_updated) WHERE type = ''LINK'';</code></pre>',
   NULL, 'NOTE',
   '2024-01-20 14:00:00+00', '2024-01-25 09:00:00+00',
   NULL, 2, true, NULL, NULL),

  (pg_temp.seed_user(), 'note-ktor-coros',
   'Kotlin Coroutines in Ktor',
   E'# Kotlin Coroutines in Ktor\n\nKtor routes run in a coroutine scope. Every handler is a `PipelineContext`.\n\n## Structured Concurrency\n\n```kotlin\ncoroutineScope {\n    val a = async { fetchUserData(userId) }\n    val b = async { fetchPermissions(userId) }\n    combine(a.await(), b.await())\n}\n```\n\n## Avoid runBlocking in Handlers\n\n`runBlocking` blocks a coroutine thread - never use inside a Ktor route. Always use `suspend` or `async`/`await`.\n\n## Cancellation\n\nKtor cancels the coroutine if the client disconnects. Check `isActive` in long-running loops.',
   E'<h1>Kotlin Coroutines in Ktor</h1><p>Ktor routes run in a coroutine scope.</p><h2>Structured Concurrency</h2><pre><code class="language-kotlin">coroutineScope {\n    val a = async { fetchUserData(userId) }\n    val b = async { fetchPermissions(userId) }\n    combine(a.await(), b.await())\n}</code></pre><h2>Avoid runBlocking in Handlers</h2><p><code>runBlocking</code> blocks a coroutine thread - never use inside a Ktor route.</p><h2>Cancellation</h2><p>Ktor cancels the coroutine if the client disconnects. Check <code>isActive</code> in long-running loops.</p>',
   NULL, 'NOTE',
   '2024-01-28 15:00:00+00', '2024-01-28 15:00:00+00',
   NULL, 1, false, NULL, NULL),

  (pg_temp.seed_user(), 'note-sec-headers',
   'HTTP Security Headers Checklist',
   E'# HTTP Security Headers Checklist\n\n| Header | Recommended Value | Purpose |\n|--------|-------------------|---------|\n| `Content-Security-Policy` | `default-src ''self''` | Prevents XSS |\n| `X-Content-Type-Options` | `nosniff` | Prevents MIME sniffing |\n| `X-Frame-Options` | `DENY` | Prevents clickjacking |\n| `Referrer-Policy` | `strict-origin-when-cross-origin` | Limits referrer info |\n| `Strict-Transport-Security` | `max-age=31536000; includeSubDomains` | Forces HTTPS |\n\n## Tools\n\n- [securityheaders.com](https://securityheaders.com)\n- [Mozilla Observatory](https://observatory.mozilla.org)',
   E'<h1>HTTP Security Headers Checklist</h1><table><thead><tr><th>Header</th><th>Recommended Value</th><th>Purpose</th></tr></thead><tbody><tr><td><code>Content-Security-Policy</code></td><td><code>default-src ''self''</code></td><td>Prevents XSS</td></tr><tr><td><code>X-Content-Type-Options</code></td><td><code>nosniff</code></td><td>Prevents MIME sniffing</td></tr><tr><td><code>X-Frame-Options</code></td><td><code>DENY</code></td><td>Prevents clickjacking</td></tr><tr><td><code>Referrer-Policy</code></td><td><code>strict-origin-when-cross-origin</code></td><td>Limits referrer info</td></tr><tr><td><code>Strict-Transport-Security</code></td><td><code>max-age=31536000; includeSubDomains</code></td><td>Forces HTTPS</td></tr></tbody></table>',
   NULL, 'NOTE',
   '2024-02-01 08:30:00+00', '2024-02-01 08:30:00+00',
   NULL, 1, true, NULL, NULL),

  (pg_temp.seed_user(), 'note-llm-arch',
   'LLM Architecture Notes',
   E'# LLM Architecture Notes\n\n## Transformer Basics\n\nAll modern LLMs use the transformer architecture (Vaswani et al., 2017):\n\n- **Multi-head self-attention** - each token attends to all others\n- **Feed-forward layers** - position-wise transformation\n- **Layer normalisation** - pre-norm vs post-norm matters for stability\n- **Positional encoding** - RoPE (rotary) is now dominant\n\n## Scaling Laws\n\nKaplan et al. (2020) showed compute-optimal training requires scaling model size and tokens together. Chinchilla (2022) revised this - most prior models were undertrained.\n\n## Inference Optimisations\n\n- **KV cache** - avoids recomputing past keys/values\n- **Speculative decoding** - draft model proposes, main model verifies\n- **Quantisation** - INT8/INT4 reduces memory 2–4x with minimal quality loss',
   E'<h1>LLM Architecture Notes</h1><h2>Transformer Basics</h2><ul><li><strong>Multi-head self-attention</strong> - each token attends to all others</li><li><strong>Feed-forward layers</strong> - position-wise transformation</li><li><strong>Layer normalisation</strong> - pre-norm vs post-norm matters for stability</li><li><strong>Positional encoding</strong> - RoPE (rotary) is now dominant</li></ul><h2>Scaling Laws</h2><p>Kaplan et al. (2020) showed compute-optimal training requires scaling model size and tokens together. Chinchilla (2022) revised this.</p><h2>Inference Optimisations</h2><ul><li><strong>KV cache</strong> - avoids recomputing past keys/values</li><li><strong>Speculative decoding</strong> - draft model proposes, main model verifies</li><li><strong>Quantisation</strong> - INT8/INT4 reduces memory 2–4x with minimal quality loss</li></ul>',
   NULL, 'NOTE',
   '2024-02-04 11:00:00+00', '2024-02-06 16:00:00+00',
   NULL, 2, true, NULL, NULL);

-- -----------------------------------------------------------------------------
-- ENTRIES - Snippets
-- plain_content = source code, content = rendered HTML
-- -----------------------------------------------------------------------------
INSERT INTO entries (user_id, id, title, plain_content, content, source, type, date_created, date_updated, props, version, starred, read, thumbnail_id) VALUES

  (pg_temp.seed_user(), 'snip-docker-comp',
   NULL,
   E'version: ''3.9''\nservices:\n  db:\n    image: postgres:16-alpine\n    environment:\n      POSTGRES_DB: appdb\n      POSTGRES_USER: appuser\n      POSTGRES_PASSWORD: changeme\n    volumes:\n      - pgdata:/var/lib/postgresql/data\n    healthcheck:\n      test: ["CMD-SHELL", "pg_isready -U appuser -d appdb"]\n      interval: 5s\n      timeout: 5s\n      retries: 5\n\n  app:\n    build: .\n    ports:\n      - "8080:8080"\n    environment:\n      DB_URL: jdbc:postgresql://db:5432/appdb\n      DB_USER: appuser\n      DB_PASSWORD: changeme\n    depends_on:\n      db:\n        condition: service_healthy\n\nvolumes:\n  pgdata:',
   E'<pre><code class="language-yaml">version: \'\'3.9\'\'\nservices:\n  db:\n    image: postgres:16-alpine\n    environment:\n      POSTGRES_DB: appdb\n      POSTGRES_USER: appuser\n      POSTGRES_PASSWORD: changeme\n    volumes:\n      - pgdata:/var/lib/postgresql/data\n    healthcheck:\n      test: ["CMD-SHELL", "pg_isready -U appuser -d appdb"]\n      interval: 5s\n      retries: 5\n\n  app:\n    build: .\n    ports:\n      - "8080:8080"\n    depends_on:\n      db:\n        condition: service_healthy\n\nvolumes:\n  pgdata:</code></pre>',
   NULL, 'SNIPPET',
   '2024-01-19 10:00:00+00', '2024-01-19 10:00:00+00',
   NULL, 1, false, NULL, NULL),

  (pg_temp.seed_user(), 'snip-py-types',
   'Python Result Type (Rust-style)',
   E'from typing import TypeVar\n\nT = TypeVar("T")\nE = TypeVar("E", bound=Exception)\n\ntype Ok[T] = tuple[T, None]\ntype Err[E] = tuple[None, E]\ntype Result[T, E] = Ok[T] | Err[E]\n\ndef ok(value: T) -> Ok[T]:\n    return (value, None)\n\ndef err(error: E) -> Err[E]:\n    return (None, error)\n\n# Usage\ndef divide(a: float, b: float) -> Result[float, ZeroDivisionError]:\n    if b == 0:\n        return err(ZeroDivisionError("division by zero"))\n    return ok(a / b)\n\nresult, error = divide(10, 0)\nif error:\n    print(f"Error: {error}")\nelse:\n    print(f"Result: {result}")',
   E'<pre><code class="language-python">type Ok[T] = tuple[T, None]\ntype Err[E] = tuple[None, E]\ntype Result[T, E] = Ok[T] | Err[E]\n\ndef ok(value: T) -> Ok[T]:\n    return (value, None)\n\ndef err(error: E) -> Err[E]:\n    return (None, error)\n\ndef divide(a: float, b: float) -> Result[float, ZeroDivisionError]:\n    if b == 0:\n        return err(ZeroDivisionError("division by zero"))\n    return ok(a / b)</code></pre>',
   NULL, 'SNIPPET',
   '2024-01-22 09:00:00+00', '2024-01-22 09:00:00+00',
   NULL, 1, true, NULL, NULL),

  (pg_temp.seed_user(), 'snip-rust-iter',
   'Rust Iterator Chaining Examples',
   E'fn main() {\n    let numbers = vec![1, 2, 3, 4, 5, 6, 7, 8, 9, 10];\n\n    // Sum of squares of even numbers\n    let result: u32 = numbers\n        .iter()\n        .filter(|&&x| x % 2 == 0)\n        .map(|&x| x * x)\n        .sum();\n    println!("Sum of even squares: {result}"); // 220\n\n    // Partition into even / odd\n    let (evens, odds): (Vec<_>, Vec<_>) = numbers\n        .iter()\n        .partition(|&&x| x % 2 == 0);\n\n    // Flat map\n    let expanded: Vec<u32> = (1u32..=3)\n        .flat_map(|x| 1..=x)\n        .collect();\n    println!("{expanded:?}"); // [1, 1, 2, 1, 2, 3]\n}',
   E'<pre><code class="language-rust">fn main() {\n    let numbers = vec![1, 2, 3, 4, 5, 6, 7, 8, 9, 10];\n\n    let result: u32 = numbers.iter()\n        .filter(|&&x| x % 2 == 0)\n        .map(|&x| x * x)\n        .sum();\n\n    let (evens, odds): (Vec&lt;_&gt;, Vec&lt;_&gt;) = numbers.iter()\n        .partition(|&&x| x % 2 == 0);\n}</code></pre>',
   NULL, 'SNIPPET',
   '2024-01-26 14:00:00+00', '2024-01-26 14:00:00+00',
   NULL, 1, false, NULL, NULL),

  (pg_temp.seed_user(), 'snip-kt-scope',
   'Kotlin - coroutineScope Parallel Fetch',
   E'import kotlinx.coroutines.*\n\ndata class UserProfile(val id: String, val name: String)\ndata class UserPosts(val userId: String, val count: Int)\ndata class Dashboard(val profile: UserProfile, val posts: UserPosts)\n\nsuspend fun fetchDashboard(userId: String): Dashboard = coroutineScope {\n    val profileDeferred = async { fetchProfile(userId) }\n    val postsDeferred   = async { fetchPosts(userId) }\n\n    Dashboard(\n        profile = profileDeferred.await(),\n        posts   = postsDeferred.await()\n    )\n}\n\nsuspend fun fetchProfile(id: String): UserProfile {\n    delay(100)\n    return UserProfile(id, "Alice")\n}\n\nsuspend fun fetchPosts(userId: String): UserPosts {\n    delay(150)\n    return UserPosts(userId, 42)\n}',
   E'<pre><code class="language-kotlin">suspend fun fetchDashboard(userId: String): Dashboard = coroutineScope {\n    val profileDeferred = async { fetchProfile(userId) }\n    val postsDeferred   = async { fetchPosts(userId) }\n\n    Dashboard(\n        profile = profileDeferred.await(),\n        posts   = postsDeferred.await()\n    )\n}</code></pre>',
   NULL, 'SNIPPET',
   '2024-01-30 11:00:00+00', '2024-01-30 11:00:00+00',
   NULL, 1, false, NULL, NULL),

  (pg_temp.seed_user(), 'snip-pg-fts',
   'PostgreSQL Full-Text Search Setup',
   E'-- Generated tsvector column with weighted fields\nALTER TABLE articles\n    ADD COLUMN ts_doc tsvector\n    GENERATED ALWAYS AS (\n        setweight(to_tsvector(''english'', coalesce(title, '''')), ''A'') ||\n        setweight(to_tsvector(''english'', coalesce(body,  '''')), ''B'')\n    ) STORED;\n\n-- GIN index for fast lookup\nCREATE INDEX articles_ts_idx ON articles USING GIN (ts_doc);\n\n-- Ranked query\nSELECT id, title, ts_rank(ts_doc, query) AS rank\nFROM   articles,\n       to_tsquery(''english'', ''rust & performance'') query\nWHERE  ts_doc @@ query\nORDER  BY rank DESC\nLIMIT  20;',
   E'<pre><code class="language-sql">ALTER TABLE articles\n    ADD COLUMN ts_doc tsvector\n    GENERATED ALWAYS AS (\n        setweight(to_tsvector(''english'', coalesce(title, '''')), ''A'') ||\n        setweight(to_tsvector(''english'', coalesce(body,  '''')), ''B'')\n    ) STORED;\n\nCREATE INDEX articles_ts_idx ON articles USING GIN (ts_doc);\n\nSELECT id, title, ts_rank(ts_doc, query) AS rank\nFROM articles, to_tsquery(''english'', ''rust & performance'') query\nWHERE ts_doc @@ query\nORDER BY rank DESC LIMIT 20;</code></pre>',
   NULL, 'SNIPPET',
   '2024-02-03 10:00:00+00', '2024-02-03 10:00:00+00',
   NULL, 1, true, NULL, NULL),

  (pg_temp.seed_user(), 'snip-rq-optimist',
   'React Query - Optimistic Update Pattern',
   E'import { useMutation, useQueryClient } from "@tanstack/react-query";\nimport { updateItem } from "@/api/items";\nimport type { Item } from "@/types";\n\nexport function useUpdateItem(listId: string) {\n  const queryClient = useQueryClient();\n\n  return useMutation({\n    mutationFn: updateItem,\n    onMutate: async (updated: Item) => {\n      await queryClient.cancelQueries({ queryKey: ["items", listId] });\n      const previous = queryClient.getQueryData<Item[]>(["items", listId]);\n      queryClient.setQueryData<Item[]>(["items", listId], (old = []) =>\n        old.map((item) => (item.id === updated.id ? updated : item))\n      );\n      return { previous };\n    },\n    onError: (_err, _updated, context) => {\n      if (context?.previous)\n        queryClient.setQueryData(["items", listId], context.previous);\n    },\n    onSettled: () => {\n      queryClient.invalidateQueries({ queryKey: ["items", listId] });\n    },\n  });\n}',
   E'<pre><code class="language-typescript">export function useUpdateItem(listId: string) {\n  const queryClient = useQueryClient();\n  return useMutation({\n    mutationFn: updateItem,\n    onMutate: async (updated: Item) =&gt; {\n      await queryClient.cancelQueries({ queryKey: ["items", listId] });\n      const previous = queryClient.getQueryData&lt;Item[]&gt;(["items", listId]);\n      queryClient.setQueryData&lt;Item[]&gt;(["items", listId], (old = []) =&gt;\n        old.map((item) =&gt; (item.id === updated.id ? updated : item))\n      );\n      return { previous };\n    },\n    onError: (_err, _updated, context) =&gt; {\n      if (context?.previous)\n        queryClient.setQueryData(["items", listId], context.previous);\n    },\n    onSettled: () =&gt; queryClient.invalidateQueries({ queryKey: ["items", listId] }),\n  });\n}</code></pre>',
   NULL, 'SNIPPET',
   '2024-02-06 13:00:00+00', '2024-02-06 13:00:00+00',
   NULL, 1, false, NULL, NULL);

-- -----------------------------------------------------------------------------
-- ENTRY_GROUPS - Tag assignments
-- -----------------------------------------------------------------------------
INSERT INTO entry_groups (group_id, entry_id) VALUES
  -- Rust book
  ('prog',       'link-rust-book'),
  ('rust',       'link-rust-book'),
  ('reading',    'link-rust-book'),
  ('oss',        'link-rust-book'),

  -- Kubernetes docs
  ('devops',     'link-k8s-docs'),
  ('kubernetes', 'link-k8s-docs'),
  ('tools',      'link-k8s-docs'),

  -- PostgreSQL docs
  ('databases',  'link-pg-docs'),
  ('reading',    'link-pg-docs'),
  ('oss',        'link-pg-docs'),

  -- HTMX
  ('webdev',     'link-htmx'),
  ('javascript', 'link-htmx'),
  ('tools',      'link-htmx'),

  -- Attention Is All You Need
  ('aiml',       'link-attention'),
  ('reading',    'link-attention'),

  -- Docker best practices
  ('devops',     'link-docker-bp'),
  ('docker',     'link-docker-bp'),
  ('tools',      'link-docker-bp'),

  -- Grafana Loki
  ('devops',     'link-loki'),
  ('tools',      'link-loki'),
  ('oss',        'link-loki'),

  -- OWASP
  ('security',   'link-owasp'),
  ('reading',    'link-owasp'),

  -- Ktor
  ('prog',       'link-ktor'),
  ('kotlin',     'link-ktor'),
  ('oss',        'link-ktor'),

  -- Ant Design
  ('webdev',     'link-antd'),
  ('javascript', 'link-antd'),
  ('tools',      'link-antd'),

  -- pgvector
  ('databases',  'link-pgvector'),
  ('aiml',       'link-pgvector'),
  ('oss',        'link-pgvector'),

  -- System Design Primer
  ('arch',       'link-sysdesign'),
  ('reading',    'link-sysdesign'),
  ('oss',        'link-sysdesign'),

  -- Notes
  ('devops',     'note-docker-net'),
  ('docker',     'note-docker-net'),

  ('databases',  'note-pg-patterns'),

  ('prog',       'note-ktor-coros'),
  ('kotlin',     'note-ktor-coros'),

  ('security',   'note-sec-headers'),
  ('webdev',     'note-sec-headers'),

  ('aiml',       'note-llm-arch'),
  ('reading',    'note-llm-arch'),

  -- Snippets
  ('devops',     'snip-docker-comp'),
  ('docker',     'snip-docker-comp'),

  ('prog',       'snip-py-types'),
  ('python',     'snip-py-types'),

  ('prog',       'snip-rust-iter'),
  ('rust',       'snip-rust-iter'),

  ('prog',       'snip-kt-scope'),
  ('kotlin',     'snip-kt-scope'),

  ('databases',  'snip-pg-fts'),

  ('webdev',     'snip-rq-optimist'),
  ('javascript', 'snip-rq-optimist');

-- -----------------------------------------------------------------------------
-- ENTRY_GROUPS - Collection assignments
-- -----------------------------------------------------------------------------
INSERT INTO entry_groups (group_id, entry_id) VALUES
  -- Work > Reference
  ('reference',  'link-rust-book'),
  ('reference',  'link-k8s-docs'),
  ('reference',  'link-pg-docs'),
  ('reference',  'link-owasp'),
  ('reference',  'note-sec-headers'),
  ('reference',  'snip-pg-fts'),

  -- Work > Projects
  ('projects',   'link-ktor'),
  ('projects',   'link-antd'),
  ('projects',   'snip-docker-comp'),
  ('projects',   'snip-rq-optimist'),
  ('projects',   'note-ktor-coros'),
  ('projects',   'note-docker-net'),

  -- Research > Papers
  ('papers',     'link-attention'),
  ('papers',     'link-pgvector'),
  ('papers',     'note-llm-arch'),

  -- Research > Talks
  ('talks',      'link-sysdesign'),

  -- Research (top-level)
  ('research',   'note-pg-patterns');

-- -----------------------------------------------------------------------------
-- COMMENTS
-- rendered_content is HTML
-- -----------------------------------------------------------------------------
INSERT INTO comments (id, entry_id, plain_content, rendered_content, date_created, date_updated) VALUES

  ('cmnt-rust-1',
   'link-rust-book',
   'The lifetimes chapter finally made the borrow checker click for me. The errors actually make sense once you understand what the compiler is preventing.',
   E'<p>The lifetimes chapter finally made the borrow checker click for me. The errors actually make sense once you understand what the compiler is preventing.</p>',
   '2024-01-16 09:00:00+00', '2024-01-16 09:00:00+00'),

  ('cmnt-rust-2',
   'link-rust-book',
   'Worth doing the rustlings exercises alongside this. Much better retention than just reading.',
   E'<p>Worth doing the <code>rustlings</code> exercises alongside this. Much better retention than just reading.</p>',
   '2024-01-17 11:00:00+00', '2024-01-17 11:00:00+00'),

  ('cmnt-k8s-1',
   'link-k8s-docs',
   'The networking section is dense. Services, endpoints, kube-proxy modes - took a few passes to really get it.',
   E'<p>The networking section is dense. Services, endpoints, kube-proxy modes - took a few passes to really get it.</p>',
   '2024-01-18 14:30:00+00', '2024-01-18 14:30:00+00'),

  ('cmnt-pg-notes-1',
   'note-pg-patterns',
   'Added the partial index pattern after a slow query in production. Cut query time from 800ms to 12ms on the entries table.',
   E'<p>Added the partial index pattern after a slow query in production. Cut query time from 800ms to 12ms on the entries table.</p>',
   '2024-01-26 10:00:00+00', '2024-01-26 10:00:00+00'),

  ('cmnt-docker-n-1',
   'note-docker-net',
   'On Linux the host network mode bypasses the entire Docker network stack - much faster for high-throughput services. Not available on Mac/Windows.',
   E'<p>On Linux the <code>host</code> network mode bypasses the entire Docker network stack - much faster for high-throughput services. Not available on Mac/Windows.</p>',
   '2024-01-20 16:00:00+00', '2024-01-20 16:00:00+00'),

  ('cmnt-attention-1',
   'link-attention',
   'The multi-head attention diagram on page 4 is the key insight. Once you see it is several attention operations in parallel with different learned projections, everything follows.',
   E'<p>The multi-head attention diagram on page 4 is the key insight. Once you see it is several attention operations in parallel with different learned projections, everything follows.</p>',
   '2024-01-21 08:00:00+00', '2024-01-21 08:00:00+00'),

  ('cmnt-sysdesign-1',
   'link-sysdesign',
   'The consistent hashing and CAP theorem sections are the most interview-relevant. The rest is solid background reading.',
   E'<p>The consistent hashing and CAP theorem sections are the most interview-relevant. The rest is solid background reading.</p>',
   '2024-02-06 09:00:00+00', '2024-02-06 09:00:00+00'),

  ('cmnt-pgvector-1',
   'link-pgvector',
   'Using this with the LLM architecture note - embedding entries at insert time for semantic search. IVFFlat index works well up to a few hundred thousand rows.',
   E'<p>Using this with the LLM architecture note - embedding entries at insert time for semantic search. IVFFlat index works well up to a few hundred thousand rows.</p>',
   '2024-02-03 14:00:00+00', '2024-02-03 14:00:00+00');

-- -----------------------------------------------------------------------------
-- DIGEST - weekly selection of unread links, regenerated by the digest worker
-- -----------------------------------------------------------------------------
INSERT INTO digests (user_id, id, entry_ids, date_created) VALUES
  (pg_temp.seed_user(), 'digest-latest', 'link-pg-docs,link-htmx,link-loki,link-ktor,link-pgvector', '2024-02-05 09:00:00+00');
