# Kestra SQL: migrations

Kestra ships the same schema for several databases: `jdbc-<dialect>/src/main/resources/migrations/` for `h2`, `mysql` and `postgres` (also `jdbc-ee-<dialect>`), same file name.

- A new migration with no counterpart for a dialect leaves that database on another schema: critical.
- An existing migration changed for one dialect only: low. A human must check that the others do not need the same fix.
- Any new migration deserves at least a low comment: a human must read it.
