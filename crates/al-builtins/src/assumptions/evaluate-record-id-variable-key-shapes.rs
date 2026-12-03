EvaluateRecordIdVariableKeyShapes => {
    id: "evaluate-record-id-variable-key-shapes",
    assumed: "`Evaluate` into a RecordId local variable of the routine's `var` section or a `var` RecordId parameter (al-sema `lower/evaluate_id.rs`, `System.EvaluateLocalVariable#1`), the table named by its name or by its number, reads empty key values that every other place refuses (al-vm `recordid_table_name::measured_empty_values`, called by `recmeta.rs` `evaluate_record_key`). The shape: the primary key is a Code field and then an Integer field, the key text has exactly two values, neither is quoted, and one or both are empty. The empty Integer value is dropped (`97412: A,` reads `SSX Composite: A`, `SSX Composite: A,` too) and the empty Code value is the empty Code (`97412: ,5` reads `\"\",5`, `97412: ,` reads `\"\"`). Only a RecordId made this way is flagged. When the other value fails (`97412: ,x`), the text takes main's path: by name the refusal of an empty value, by number main's false, unflagged. Every other text takes main's path, unflagged: a key of other field types or of another number of fields (a key of three fields is not measured), another number of values, a quoted value next to an empty one, and a quote that is not closed. On the name path main refuses these; on the number path (`evaluate-record-id-table-number`) main answers false with its last error `The value \"<text>\" can't be evaluated into type RecordID.`. A record field, a global, a value parameter, a FieldRef and a filter text keep the refusals of `evaluate_record_key`.",
    tests: "No Microsoft test. Found by review round 1 of runner PR 10103 (al-runner issue 10050, an outside reporter).",
    probe: "Corpus PR 1863 (merged, not yet pinned), tests/al-language/format-evaluate/EvaluateRecordIdTableNumberReaders.al: RecordId_ExistingTable_QuoteAndEmpty_A (:482), _QuoteAndEmpty_B (:512), RecordId_ExistingTable_EmptyValues_A (:542), _EmptyValues_B (:572); equal on the local BC of each of the three tested majors.",
    awaiting: Awaiting {
        issues: &[10050],
        cases: &[r#"corpus-pr1863:"SSX Evaluate RecordId Readers""#],
        since: "2026-12-03",
    },
}
