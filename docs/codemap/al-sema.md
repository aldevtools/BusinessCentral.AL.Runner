Code map of the crate `al-sema`, one part of `docs/codemap.md`.
Line format and rules: the head of `docs/codemap.md`.

### al-sema

- `alcodes.rs`: Compile errors with AL compiler codes. Entry: `not_checked_reason`.
- `alcodes/` (22 files): AL code-shape handling (keywords, enums, pages); see each file's `//!` header.
- `features.rs`: AL0666 for a property, data type. Entry: `check`.
- `property_values.rs`: AL0169, a property set to a name that is none of its values. Entry: `check`.
- `base_access.rs`: Page and report extension code that names the base… Entry: `PINNED`.
- `calcformula.rs`: `CalcFormula` property of a FlowField, as syntax. Entry: `Formula`.
- `check/` (26 files): Resolves names, member access and calls; the file list is in `check/mod.rs`. Entry: `check_with`.
- `lib.rs`: Crate root of the semantic model.
- `lower/` (25 files): Lowers resolved syntax to the typed IR (ADR-011); files: `lower/mod.rs`. Entry: `Lowered`.
- `lower/control_add_in.rs`: `CurrPage.<usercontrol>` names and calls. Entry: `usercontrol_name`.
- `lower/decimal_format.rs`: Where a Decimal field's places come from when formatted. Entry: `decimal_field_format`.
- `members.rs`: Members of objects: table fields, enum values. Entry: `MemberTable`.
- `provided.rs`: Dependency objects whose lowered form comes… Entry: `DepSet`.
- `own_named_page_methods.rs`: Page method named like one of the page's own… Entry: `platform_beside_own`.
- `pages.rs`: Pages for the test client (ADR-012). Entry: `expand`.
- `queries.rs`: Query objects (corpus query/). Entry: `QueryLayout`.
- `quoted_filter.rs`: A constant filter written as one AL string, and how a `CalcFormula` reads it. Entry: `calc_formula_read`.
- `relation.rs`: `TableRelation` property text → arms. Entry: `ParsedArm`.
- `reports.rs`: Report objects: dataset walk, columns. Entry: `layout`.
- `reports/column_source.rs`: Report column sources: one parser, measured shapes.
- `types.rs`: Semantic types (Ty) and their display names. Entry: `Ty`.
- `workspace.rs`: Set of apps: parse every file.
- `workspace/moved_tables.rs`: Workspace table kept as the… Entry: `moved_table_of_dependency`.
- `workspace/package_path.rs`: Encoded package path. Entry: `package_entry_path`.
- `workspace/subscriber_publisher.rs`: Object an `[EventSubscriber]` names…
- `workspace/stored.rs`: Stored compile's workspace. Entry: `Workspace::stored`.
- `workspace/dump.rs`: Workspace layer's equality dump. Entry: `canonical_dump`.
- `workspace/implied_use.rs`: Apps that used an implied dependency. Entry: `Workspace::apps_using_implied_dependencies`.
- `xmlports.rs`: XmlPort objects (Format = Xml). Entry: `RawNode`.
- `xmlports/empty_prefix.rs`: XmlPort `NamespacePrefix = ''` read as the omitted property, and the root of an export with a `""` entry in `Namespaces`, written without its prefix. Entry: `serve`.
- `xmlports/namespaces.rs`: XmlPort Namespaces rules. Entry: `resolve`.
