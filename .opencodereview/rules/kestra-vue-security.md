# Kestra Vue: security

Threat model: a flow author is not a trusted admin. Flow and task descriptions, log lines, task outputs, plugin docs and webhook payloads are attacker-controlled, stored or reflected.

- `v-html` with a static `$t()` string is fine. As soon as a value is interpolated, escape it with `escapeHtml()` (`design-system/src/utils/lang.ts`), as in `v-html="$t('confirm delete execution', {id: escapeHtml(execution.id)})"`. A new `v-html` sink on any other value is a finding unless it goes through `escapeHtml()` or `KsMarkdown`.
- User-authored markdown (descriptions, blueprints) renders through `KsMarkdown` (js-xss allowlist, `<iframe>` limited to YouTube). `:xss-protection="false"` on user-authored content is a finding.
