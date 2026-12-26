Code map of the crate `al-cache`, one part of `docs/codemap.md`.
Line format and rules: the head of `docs/codemap.md`.

### al-cache

- `format.rs`: Cache entry file: header, dictionary. Entry: `build`.
- `index.rs`: Index entry: the scan of the dependency sources. Entry: `build_index`.
- `key.rs`: Compile cache key.
- `workspace.rs`: Workspace layer file. Entry: `build_workspace`, `open_workspace`.
- `lib.rs`: Crate root of the compile cache format (ADR-022).
