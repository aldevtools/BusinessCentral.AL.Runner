Code map of the crate `al-ir`, one part of `docs/codemap.md`.
Line format and rules: the head of `docs/codemap.md`.

### al-ir

- `body.rs`: `Body`, the statements of a routine.
- `head.rs`: `ObjectHead`, what a pass over all objects reads… Entry: `ObjectHead::of`.
- `keys.rs`: what key declarations say as text (names a property lists, TableTypes whose Key rows are measured). Entry: `listed_names`.
- `lib.rs`: Typed IR and app facts (`AppInfo`, `is_microsoft_publisher`). Entry: `Program`.
- `relation.rs`: The arms of a `TableRelation`. Entry: `RelationArm`.
- `sym.rs`: Symbolic form of an object: the keys. Entry: `ObjKey`.
- `walk.rs`: Every reference to another object, routine. Entry: `walk_object`.
- `report_layouts.rs`: extension layout facts of a run and Report Layout List. Entry: `extension_layouts_measured`.
