# Kestra Java: plugin tasks and triggers

A flow author is not a trusted admin: property values, inputs, webhook payloads, upstream task outputs and remote data (file names listed from S3 or SFTP, archive entries, API response bodies) are attacker-controlled. Plugin code runs in the worker JVM with the worker's filesystem, network and environment, with no sandbox. A flow author writing `commands` is expected code execution: the finding is a value the author did not write reaching a shell, query, file path or HTML.

## Lifecycle and state
- A task or trigger is stateless. Report a connection pool, a cached or long-lived client, an open session or file handle, a cache, a counter or a "last seen" value kept on the instance or in a `static` field. The client is built in `run()` or `evaluate()` and closed in try-with-resources or `finally`. State that must survive goes to the namespace KV store or internal storage. A realtime trigger may hold its connection, but frees it on stop and rebuilds it on restart.
- A task that starts a remote cancellable resource (job id, running query, spawned process, open stream) must override `kill()`, or the resource keeps running and billing after a kill or a timeout. `kill()` and `stop()` never throw and never block: they catch and log cancellation failures. State fields for it (`AtomicBoolean`, `AtomicReference<Runnable>`, `CountDownLatch`) carry `@EqualsAndHashCode.Exclude` and `@ToString.Exclude`.
- A polling trigger persists a watermark (last-seen id, sequence number or timestamp) in the namespace KV store and advances it on every poll, not only when it fires. Without it the trigger fires again on an item it already delivered.
- On Kestra 2.1 and later, a task that submits remote work it cannot cheaply redo (job id, long export cursor) stores it with `runContext.checkpoints()` and reattaches on retry. Only ids and cursors, never secrets or large payloads.

## Properties and outputs
- An input is a `Property<T>`. A mandatory property carries `@NotNull`. A property with a default is rendered with `.orElse(default)`, never `.orElseThrow()`, which defeats the default.
- `version` is a reserved property name. A name declared by `Task` or `AbstractExecScript` (`id`, `type`, `retry`, `timeout`, `runner`, `env`, `interpreter`, `durable`, `inputFiles`, `outputFiles`, …) is never reused with another type or meaning.
- An input that accepts an inline list or a `kestra://` URI uses `Data` / `Data.From`, not hand-rolled URI detection or Ion parsing.
- A task with no output declares `RunnableTask<VoidOutput>` and returns `null`. Returning `new VoidOutput()` makes the worker fail to emit the result on Kestra 2.0 and the execution stays in `RUNNING`.
- A task that reads stored Ion files through a text reader (`BufferedReader`, `Files.lines`) breaks on Kestra 2.0, which writes binary Ion: use `FileSerde.read`.
- Every `runContext.metric(...)` has a matching `@Metric`. A secret is never an output field.

## Calls, serialization and versions
- An external call goes through Kestra's `HttpClient` unless an official SDK is required. Handle timeouts, non-2xx responses, partial failures and an empty body before deserialization (a 200 with an empty body otherwise ends in a raw Jackson error).
- No hand-rolled retry loop and no `RetryUtils`: tasks with `HttpConfiguration` use `options.retry`.
- A class mapping an external API response has `@JsonIgnoreProperties(ignoreUnknown = true)`. Mappers come from `io.kestra.core.serializers`. A mapper returned by `JacksonMapper.of*()` is never reconfigured (`registerModule`, `configure`): it is a process-wide singleton, `copy()` it first.
- Reflection (`Class.forName`, `getMethod`, `setAccessible`) to pick a core API by version is a finding: bump `kestraVersion` and call the API directly. A plugin on the 1.3 line must not call a core API whose signature or behaviour changed in 2.0.
- A Lombok-generated builder type (`Output.OutputBuilder`) in a method signature breaks `javadoc` while tests still pass.

## Security
- A credential property (password, API key, token, private key) without `@PluginProperty(secret = true)`. Every secret field also carries `@ToString.Exclude`: `secret = true` only masks the schema and UI, Lombok's `toString()` still prints it.
- A secret passed to `runContext.logger()`, logged, put in an `Output`, or read from `e.getMessage()` into task output or logs. Masking matches the literal value, so any derived form leaks.
- TLS or hostname verification disabled.
- An HTTP response body read whole into `byte[]`, `String` or `List` with no cap: stream it.
- `{{ }}` evaluated outside `runContext.render()`, or `contains("{{")` for template detection (use `PebbleUtil`, it also detects `{% %}`). A rendered value is still untrusted: it goes into a shell, query, path or HTML only bound or escaped for that destination. An `@Example` that inlines `{{ inputs.* }}` into `commands` is the same finding.
- A shell string (`sh -c`, `ProcessBuilder`, `Runtime.exec`) built by concatenating a rendered property: use an argument array, or `env` plus `"$VAR"`.
- A local path from a property, a remote file name or an archive entry without `normalize()` and a re-asserted `startsWith(base)`, a check on `/` but not `\`, or a hand-written `contains("../")`.
- A regex from a property compiled with a bare `Pattern.compile` and no complexity check or timeout. A zip, tar or gzip from a user or remote system extracted with no cap on entries and on decompressed bytes, or a limit read from `ZipEntry.getSize()` (written by the attacker, can be `-1`).
- A user-supplied URL fetched with a raw HTTP client (`java.net.http`, OkHttp, Apache): it bypasses the allow and deny list. Private and metadata ranges are not blocked by default, so Kestra's `HttpClient` is not proof of safety either.
- Weak crypto (MD5, SHA-1, DES, ECB mode), a hardcoded key or IV. XML parsing without `FEATURE_SECURE_PROCESSING` (XXE). `ObjectInputStream` on external data.
- A `ui/` component of the plugin that renders task config, outputs or metrics with `v-html` or `innerHTML`, or a data-derived URL on `href` or `src` without an `http:` or `https:` check.
