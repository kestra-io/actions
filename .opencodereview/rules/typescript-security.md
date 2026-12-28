# TypeScript: security

Treat every value a user, a tenant or an outside system controls as attacker-controlled.
- `innerHTML`, `outerHTML`, `document.write` or `dangerouslySetInnerHTML` with a value; unescaped interpolation into the DOM.
- A URL put on `href` or `src` without a scheme check. `new URL(value)` succeeding proves nothing, it parses `javascript:alert(1)`: require an explicit `http:` or `https:` scheme.
- Markdown link syntax `[text](url)` is a separate path from the raw-HTML allowlist: a parsed link node's `href` needs the same scheme check (a `javascript:` URL through a Markdown link was a published advisory).
- Building HTML from untrusted text: sanitize first, then decorate (sanitize the raw text, then convert ANSI codes, then linkify).
- A token or secret in `localStorage`, `sessionStorage` or the bundle.
- A new dependency pulled in without a reason.
- Secrets in code or logs.
