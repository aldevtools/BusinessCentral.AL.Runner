EvaluateRecordIdVariableKeyShapes => {
    id: "evaluate-record-id-variable-key-shapes",
    assumed: "`Evaluate` into a RecordId local variable of the routine's `var` section or a `var` RecordId parameter (al-sema `lower/evaluate_id.rs`, `System.EvaluateLocalVariable#1`), the table named by its name or by its number, reads two key shapes that every other place refuses (al-vm `recmeta.rs` `evaluate_record_key`, `into_variable`). A quote that is not closed in the key text gives false, the RecordId unchanged, with the last error of a rejected key (the last error is not measured). An empty value that is not quoted is dropped when it is the last of two or more values and its key field is an Integer (`97412: A,` reads `SSX Composite: A`, `SSX Composite: A,` too), and reads as the empty Code when it is not the last value and its key field is a Code (`97412: ,5` reads `\"\",5`, `97412: ,` reads `\"\"`). An empty last value of another field type, an empty value of another type before the last, a key of a Code and a Text field (`recordid_code_text`), an Option field of a composite key, a record field, a global, a value parameter, a FieldRef and a filter text keep the refusals of `evaluate_record_key`.",
    tests: "No Microsoft test. Found by review round 1 of runner PR 10103 (al-runner issue 10050, an outside reporter).",
    probe: "Corpus PR 1863 (open), tests/al-language/format-evaluate/EvaluateRecordIdTableNumberReaders.al: RecordId_ExistingTable_QuoteAndEmpty_A (:482), _QuoteAndEmpty_B (:512), RecordId_ExistingTable_EmptyValues_A (:542), _EmptyValues_B (:572); equal on the local BC of each of the three tested majors.",
    awaiting: Awaiting {
        issues: &[10050],
        cases: &[r#"corpus-pr1863:"SSX Evaluate RecordId Readers""#],
        since: "2026-12-03",
    },
}
