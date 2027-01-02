Code map of the crate `al-data`, one part of `docs/codemap.md`.
Line format and rules: the head of `docs/codemap.md`.

### al-data

- `contract.rs`: Conformance suite every `Store` must pass. Entry: `table`.
- `lib.rs`: Store trait and table definitions. Entry: `Store`.
- `memory.rs`: In-memory store on persistent maps. Entry: `MemStore`.
- `memory/` (15 files): Parts of `MemStore`; each file's `//!` header says what it owns.
- `memory/ordered.rs`: The assumption marks an order rests on, raised by the reads that use it. Entry: `Ordered`.
