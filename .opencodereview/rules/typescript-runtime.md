# TypeScript: runtime

- Memory leaks: an event listener, timer, observer or subscription created on mount and not cleaned up on unmount; a store entry that grows forever.
- Concurrency is a detection check, not a verdict: a web worker, promises raced or fired without `await`, concurrent requests with no cancellation, a shared store written from more than one async path, `setInterval` driving state. When the diff adds or changes one, leave a low comment naming the mechanism. Raise the severity only for a concrete defect.
- Performance: a long list rendered without virtualization, work done in a render path, a heavy computation not memoized, a new dependency that grows the bundle.
