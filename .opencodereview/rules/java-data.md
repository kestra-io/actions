# Java: data safety and database impact

- Anything that can destroy or lose data (critical case 2).
- A new query with no supporting index, a full table scan, a query on a hot path, a widened lock.
