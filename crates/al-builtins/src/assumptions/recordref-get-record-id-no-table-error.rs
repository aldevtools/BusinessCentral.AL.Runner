RecordRefGetRecordIdNoTableError => {
    id: "recordref-get-record-id-no-table-error",
    assumed: "`RecordRef.Get(R)`, where R is the RecordId `Evaluate` made of a table number no table has (assumption `evaluate-record-id-unknown-table-number`), on a ref never opened and on a ref open on a table, leaves the ref unchanged (al-vm `refs.rs` `rr_get_record_id_no_table`). With the result used it answers false and sets the last error: code `MetadataNotFound`, the text of al-builtins `metadata_not_found::metadata_not_found_text` (below table 2000000000 `\\      The metadata object Table <n> was not found.` and the republish hint, from 2000000000 `\\      The system metadata object Table <n> was not found.` and the technical-upgrade hint). As a statement it raises the missing-object error of table <n>. For these errors and for the missing-object error of table 0 that `RecordRef.Get` of an empty RecordId raises as a statement, `GetLastErrorCallStack` answers `''` (al-builtins `native/error_fns.rs` `get_last_error_call_stack` reads `AlError::stackless`); every other reader of the error keeps main's frames. GetLastErrorText(true) and GetLastErrorObject of the used form refuse (origin and exception not measured).",
    tests: "No Microsoft test. Runner issue 10128, an outside reporter's repro (al-runner issue 10050).",
    probe: "Corpus PR 1877 (draft, not yet pinned), tests/al-language/format-evaluate/RecordRefGetNoTableLastError.al: RecordRefGet_NoTable1_Used (:119) and _Stmt (:133), 98765 (:147, :161), 99999 (:175, :189), 1999999999 (:203, :217), 2000000000 (:231, :245), 2147483647 (:287, :301), RecordRefGet_EmptyRecordId_Stmt (:343); equal on the local BC 27.5, 28.5 and 29.0.",
    awaiting: Awaiting {
        issues: &[10128],
        cases: &[r#"corpus-pr1877:"ERK RecordRef Get No Table""#],
        since: "2026-12-03",
    },
}
