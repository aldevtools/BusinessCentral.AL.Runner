EvaluateRecordIdTableNumber => {
    id: "evaluate-record-id-table-number",
    assumed: "`Evaluate` into a RecordId local variable of the routine's `var` section or a `var` RecordId parameter (al-sema `lower/evaluate_id.rs`, `System.EvaluateLocalVariable#1`), without a number or with number 0 or 9, with the result used or as a statement, reads a table NUMBER in place of the table name (al-vm `recordid_table_name::table_by_number`): the part before the colon, blanks around it dropped and double quotes around it removed, is a `+` or nothing and then ASCII digits (leading zeros allowed) of a number from 1 up to 2147483647, no table has that text as its exact name and no table name starts with it, and one table has that number. The RecordId is that table's, with the key read as for the name form; only that RecordId is flagged. A key the table rejects (EvaluateRecordIdTableNumber.al:140 `97413: abc`, too many values, a Code value too long) keeps main's answer, false and not flagged; a quote not closed and an empty unquoted key value are read as `evaluate-record-id-variable-key-shapes` says. Every other text keeps the readers of `refs.rs` (false): a decimal point, a minus sign, zero, a number above 2147483647, single quotes, and a number no table has outside the shape of `evaluate-record-id-unknown-table-number`. A record field, a global, a value parameter, a return value, an array element and a FieldRef keep the name form only.",
    tests: "No Microsoft test. The repro of al-runner issue 10050 (an outside reporter): `91596: E1` gives true, `GHN Row: E1` and TableNo 91596.",
    probe: "Corpus PR 1863 (open), tests/al-language/format-evaluate/EvaluateRecordIdTableNumber.al: RecordId_TableNumber_OneFieldKey (:98), _Unknown (:144), _Composite (:172), _Quoting (:194), _Format9AndRoundTrip (:230); equal on the local BC of each of the three tested majors.",
    awaiting: Awaiting {
        issues: &[10050],
        cases: &[r#"corpus-pr1863:"SSX Evaluate RecordId""#],
        since: "2026-12-02",
    },
}
