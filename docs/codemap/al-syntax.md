Code map of the crate `al-syntax`, one part of `docs/codemap.md`.
Line format and rules: the head of `docs/codemap.md`.

### al-syntax

- `ast.rs`: Typed views over the untyped tree. Entry: `routines_in`.
- `builder.rs`: Green tree construction for the parser. Entry: `TreeCache`.
- `grammar/` (5 files): AL grammar. Files: `declarations.rs`, `expressions.rs`, `mod.rs`, `objects.rs`, `statements.rs`
- `lexer.rs`: Lossless lexer. Entry: `lex`.
- `lib.rs`: Crate root of the AL syntax: lexer, parser, tree, AST views.
- `parser.rs`: Parser infrastructure and the parse entry points. Entry: `parse`.
- `preprocessor.rs`: Token-level preprocessor (#if and friends). Entry: `preprocess`.
- `splice.rs`: Adds the routines the compiler generates… Entry: `splice_routines`.
- `scan.rs`: Cheap declaration scan: objects, ids, subscribers.
- `syntax_kind.rs`: Every token and node kind.
