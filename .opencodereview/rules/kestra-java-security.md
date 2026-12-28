# Kestra Java: security helpers

Threat model: in Kestra a flow is user-authored code and a flow author is not a trusted admin. Flow YAML, inputs, task outputs, logs, namespace-file paths and webhook payloads are attacker-controlled. A Pebble function runs in-process with the full privileges of the worker or server JVM. A webhook key is a secret.

Kestra already has a helper for each class below. Hand-rolling a weaker one is a finding.

In a repository that sets `kestraVersion` in `gradle.properties` (a plugin), read it before recommending a core helper, and never recommend one the version lacks. On an older version, describe the behaviour to implement by hand, or the version bump. Helpers by first version: `PebbleUtil` 1.3.12; `RegexUtils`, `ProtectedZipInputStream`, `FileUtils` (`isParentTraversal`, `isSafeRelativePath`) and the `HttpClient` allow and deny list 2.0.0; the `escapeChar('shell')` filter 1.0.0.

## Query injection (SQL, JSONB, jq, Elasticsearch query_string)
- Bind the value, keep the field name a code-owned constant (`Map<Enum, String>` as in `JdbcFilterService`, `AbstractJdbcRepository`). A column, sort key, JSONB path or `query_string` built from the request is a finding.
- A user `sort` is resolved against an allowlist (`NonSortableFields.DEFAULT`) and an unknown field throws `IllegalArgumentException` with a fixed message, never the driver's parse error.
- Binding is not enough when the value lands in a second language: escape for jq strings (`H2Functions.escapeJqString`) and for LIKE (`MysqlRepository.escapeForLike`).
- Do not copy the concatenated `"MATCH (" + String.join(...) + ") AGAINST (?)"` shape into new code: it is safe only while the part is a code-owned literal.

## Secrets and enumeration
- Compare a secret, token, webhook key or password hash with `AuthUtils.constantTimeEquals()`, never `equals()`. Keep the non-short-circuiting `&` where bcrypt must run even when the username is wrong.
- Return the same status and message whether a resource is missing or the credential does not match (`"Webhook not found"` for both). Put the detail in `log.debug`, not in the response. Authentication failures return a bare 401.

## Errors
- Let exceptions reach `ProblemFactory`: for 5xx it returns a fixed detail and a `traceId`. For a 4xx whose message may name an internal class or field (a Jackson decoding failure), use `responseWithoutMessage(...)`.
- The message of an `HttpStatusException` below 500 is returned verbatim, so it is public API.

## ReDoS and zip bombs
- A regex over user input: `RegexUtils.matcher(...)` for regexes run in Java (deadline-checked), `RegexUtils.isSafeUserRegex(pattern)` for regexes sent to the database (Postgres `~`, MySQL `REGEXP`). A new field that takes a flow author's regex uses the safe check (`SafeRegexValidator`), not a bare `Pattern.compile` or `@Regex` alone.
- A user ZIP is opened with `ProtectedZipInputStream.of(inputStream, config)`, never `new ZipInputStream(...)` or a `TarArchiveInputStream` on user bytes. Limits are enforced on the decompressed bytes, never on `ZipEntry.getSize()` or `getCompressedSize()`. `ZipBombDetectedException` must propagate: rethrow it before any broad catch.

## SSRF
- Outbound calls go through `io.kestra.core.http.client.HttpClient` with `kestra.tasks.http.allowed-list` / `denied-list`. The validation interceptor sits after `ChainElement.REDIRECT` so it re-runs on every redirect hop: moving it to a request interceptor is a finding. Matching is on the parsed authority and exact host (subdomains need `*.`); do not reintroduce substring or silent subdomain matching.
- There is no built-in block of private, link-local or metadata ranges, and IP representations are not all normalized. A new feature that fetches a URL supplied by a flow author must not assume SSRF is handled.

## Deserialization
- No `objectMapper.activateDefaultTyping(...)`. No new `@JsonTypeInfo(use = Id.CLASS)`: use `Id.NAME` with an explicit set of registered subtypes. Never bind YAML through SnakeYAML's generic `Constructor`; keep `YamlParser` and `JacksonMapper` (`StreamReadConstraints`, `USE_NATIVE_TYPE_ID = false`).

## Path traversal and tenant isolation
- Use `FileUtils.isParentTraversal()` (it normalizes `/` and `\`, and expects a percent-decoded path) or `isSafeRelativePath()`. A fresh `path.contains("../")` check is a finding (it misses backslash and NUL payloads).
- Order as in `LocalStorage`: canonicalize separators, validate, `resolve().normalize()`, then re-assert the result still starts with the base path.
- Storage paths stay rooted under `basePath/tenantId`; `NamespaceFile` rejects a URI outside its namespace prefix.

## Pebble
- `ExtensionCustomizer` strips `include`, `import`, `extends`, `embed`, `from`. `PebbleEngineFactory` uses an allowlist (`SAFE_DISPLAY_FUNCTIONS`): a new function is inert until allowlisted. A side-effecting function (like `http()`) must be blocked, not only masked, because masking still invokes the delegate.
- Secret masking in logs and outputs matches the secret's own value: a Pebble filter chain (reverse, substring, case) defeats it. It is a UI convenience, not a boundary.
- `autoEscaping(false)` is deliberate (output is YAML or data). Pebble output rendered into an HTML context must be escaped manually.
- Keep `MAX_RENDERING_AMOUNT` and `RenderLimits.ensureAtMost()` before allocating for any filter or function that materializes a collection or string. Detect delimiters with `PebbleUtil`, never a check for `{{` alone (it misses `{% %}`).
- A new built-in class or method added to the Pebble context needs an allowlist decision first.

## Auth and route matching
- A route is never anonymous by virtue of a string prefix (`/api/v1/main/executions/webhook/` also matches a namespace named `webhook`). Gate on the resolved route's identity, with a marker annotation on the specific public handlers.
- A filter and the router must agree on raw vs decoded paths: security filters match every request and decide against both the raw and the normalized path. A component that rewrites a path rebuilds the URI from already-encoded components (no decode-then-reencode, it corrupts encoded characters and IPv6 hosts). Ask for a test with a percent-encoded separator.

## Object-level authorization (IDOR)
- Derive tenant, namespace and owner from the authenticated context, then check the requested object falls inside it. An id in the request is never pre-scoped.
- A `startsWith` scope check needs a separator: equal to the parent, or starting with parent plus a dot (`KVStoreService`). Check an existing `startsWith` before copying it.
- A destructive bulk operation defaults to nothing or exactly what was asked, never the whole tenant. It checks the right action (DELETE, not only UPDATE) on each object it touches; a service method such as `FlowService.delete` does not check permissions. A soft-deleted or disabled object is rejected on every path that can act on it.

## OS command injection
- An input, webhook body field or external task output rendered into a script task `commands` with Pebble lands raw in the shell string. Pass it through `env` and reference `"$VAR"`. If inline, single-quote it and use `escapeChar('shell')`. Do not concatenate an input into a shell string even with quoting.
- `interpreter`, `beforeCommands`, `entryPoint`, `image`, `user` and `privileged` are code: never built from an input or untrusted value. Plugin code starting a process passes an argument array to `ProcessBuilder`, not one string for a shell.
- The Process runner and a mounted Docker socket give host access: they are not isolation.

## CSV and HTTP header sinks
- A CSV export of a user string starting with `=`, `+`, `-` or `@` needs the leading character neutralized, only for string cells in a file a person opens in a spreadsheet, never numeric cells or data-pipeline CSV. The shared `CSVUtils` does not do it.
- A `Content-Disposition` filename built by concatenation is header injection: use `StreamedFile#attach()` (RFC 6266 encoding).
