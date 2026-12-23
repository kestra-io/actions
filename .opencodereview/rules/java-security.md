# Java: security

Treat every value a user, a tenant or an outside system controls as attacker-controlled: request bodies and parameters, uploaded files, stored user content, logs, webhook payloads.
- Injection (SQL, shell, template). A column, sort key or JSON path taken from the request instead of a code-owned field map. Values concatenated into a query instead of bound.
- Missing authorization or tenant scoping. A lookup by id that does not re-derive the tenant or scope from the authenticated caller (IDOR). A scope check by string prefix with no separator (`com.a` matches `com.ab`). A bulk delete or update whose default scope is the whole tenant, or that checks UPDATE where it deletes.
- A route decided by a string prefix, or a filter that matches the raw path while the router dispatches on the decoded one: ask for a test with a percent-encoded separator (`%2F`).
- A secret or key compared with plain equality instead of a constant-time comparison; a different response for "not found" and "wrong key".
- An error message that reaches the client with internal detail; a user regex run without a timeout or size limit; a user archive extracted without entry-name and size checks; a path built from user input with no traversal check and no re-check of the base folder; polymorphic deserialization driven by class names in the payload; a response header built by concatenation; a user-controlled URL fetched server-side.
- A CSV export of a user string starting with `=`, `+`, `-` or `@`.
- A template engine exposed to users with side-effecting functions, or with output rendered into HTML unescaped.
- Hand-rolling a weaker version of a helper the project already has is a finding.
- Secrets in logs, outputs or code.
