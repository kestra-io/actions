# TypeScript: regression sweep and conventions

- Any behaviour that works at the merge-base and does not after this diff (see critical case 1). State whether the linked issue declares it: quote the line, or say the issue does not ask for it.
- A rule of the repository's own guide (AGENTS.md, CLAUDE.md) that the diff breaks. Cite the rule.
- When the pull request also changes the backend: a JSON field the UI reads that was renamed or removed, a route, method or status code the UI does not follow, a new enum value the UI does not handle, a required request field the UI does not send.
