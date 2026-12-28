# Vue: security

- `v-html` with a value, not a static string, is an XSS sink: escape the value first, or render it as text. A new `v-html` on user-controlled data is a finding.
- A data-derived value bound with `:href`, `:src` or `v-bind` needs the explicit `http:` or `https:` scheme check, as for any link.
