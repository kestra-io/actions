# Java: architecture

Ask whether the change fits the system it lands in. For each block the diff adds (type, module, persistence model, endpoint, event, handler, helper), find its precedent: code at the merge-base that plays the same role. Search by role, not by name. Report a design remark only with a basis, and quote it:
- precedent: existing code that does the same job. "The codebase does X" needs two, or one whose own documentation says it is meant for this case;
- duplicate: the second copy of the same rule inside the diff;
- rule: the line of the repository guide it breaks;
- consequence: a concrete failure the design causes.
A principle alone is not a basis, and a pattern the PR introduces twice is a duplicate, not a precedent. Report these at low (precedent, duplicate, rule). Use medium only for a consequence that passes the medium test. When existing precedents disagree, leave a low comment naming both.
Look for: a cross-cutting concern (authorization, auditing, validation, transactions, logging, error mapping) handled by another mechanism than its precedents; a helper, format or algorithm that already exists, written again; a business rule in a transport layer (controller, handler, command), or a persistence or framework type leaking into an API; a dependency against the module direction or a new cycle; a required step done through an implicit channel (global event, hook, reflection registry), worst when its failure is swallowed; persistent state with no clear owner, no cleanup when its tenant or parent goes away, or the same fact stored twice with nothing keeping both in step.
