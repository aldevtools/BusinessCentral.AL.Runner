Code map of the crate `al-data`, one part of `docs/codemap.md`.
Line format and rules: the head of `docs/codemap.md`.

### al-data

- `contract.rs`: Conformance suite every `Store` must pass. Entry: `table`.
- `lib.rs`: Store trait and table definitions. Entry: `Store`.
- `memory.rs`: In-memory store on persistent maps. Entry: `MemStore`.
- `memory/` (17 files): Parts of `MemStore`; each file's `//!` header says what it owns.
- `memory/guid_holders.rs`: How many rows hold an id in a field, without a scan per question. Entry: `MemStore::any_row_holds_guid`.
- `memory/ordered.rs`: The assumption marks an order rests on, raised by the reads that use it. Entry: `Ordered`.
