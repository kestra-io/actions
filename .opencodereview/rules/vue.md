# Vue

Architecture. Find the precedent first (see the TypeScript architecture rule) and report only with a basis, at low:
- A composable, design-system component or formatter written again inline instead of the existing one.
- A component reaching into a child's refs or instance methods; deep prop drilling where precedents use `provide`/`inject` or a store.
- A shared component importing a page or a store instead of receiving it through props or events.
- A watcher on another store used to trigger a required step.
- A store entry with no owner, not cleared on logout or on a change of scope (tenant, namespace), or the same value in a store and in the URL query with nothing syncing them.

Runtime:
- A listener, timer, observer or subscription created in `setup` and not removed in `onUnmounted` or `onScopeDispose`.
- A `deep` watcher on a large object; a heavy computation in the template or in a method called from it instead of a `computed`; a long `v-for` list without virtualization.
