EvaluateRecordIdUnknownTableNumber => {
    id: "evaluate-record-id-unknown-table-number",
    assumed: "`Evaluate` into a RecordId local variable of the routine's `var` section or a `var` RecordId parameter (al-sema `lower/evaluate_id.rs`, `System.EvaluateLocalVariable#1`), without a format number or with number 0, with the result used or as a statement, of a text that is a number no table has (al-vm `recordid_table_name::record_id_of_no_table`): plain digits with no sign, blank, quote or leading zero, from 50000 to 99999, then a colon, one blank and one key value of ASCII letters and digits. The answer is true and the RecordId is one of that table number with no key. `Format` of it, with no further argument or with length 0 and format number 9 (al-builtins `native/format_fns.rs` `format_record_id_no_table`), gives `Table <number>`, and `TableNo` gives the number. Every other reader of such a RecordId refuses: Format with other arguments, a Variant or a message, GetRecord, comparison, Get, a stream write, TestField, a key. Every other text keeps the answer of `evaluate-record-id-table-number` (false).",
    tests: "No Microsoft test. The repro of al-runner issue 10050 (an outside reporter).",
    probe: "Corpus PR 1863 (open), tests/al-language/format-evaluate/EvaluateRecordIdTableNumber.al: `stmt unknown number` (:120, :139), `unknown number` (:148, :158), `prior value kept on failure` (:250, :259); equal on the local BC of each of the three tested majors.",
    awaiting: Awaiting {
        issues: &[10050],
        cases: &[r#"corpus-pr1863:"SSX Evaluate RecordId""#],
        since: "2026-12-02",
    },
}
