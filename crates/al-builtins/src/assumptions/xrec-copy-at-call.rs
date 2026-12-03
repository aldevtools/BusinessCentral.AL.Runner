XrecCopyAtCall => {
    id: "xrec-copy-at-call",
    assumed: "xRec of an Insert(true), Delete(true), Modify(true) or Rename statement of AL code on a Record variable, outside a TryFunction, standing in a [Test] method or procedures without attributes it called, on a record with the facts of al-vm `records/insert_delete_xrec.rs` `record_miss` (al-vm `records/write_call_xrec.rs`, `Session::write_call_miss`), on any table with its table extensions in any apps: (1) a table procedure called on Rec while the call runs, from the table's or an extension's trigger directly or through an extension procedure and a codeunit, gets a copy of Rec at the call; (2) the OnValidate of a Validate on Rec in a trigger of the call gets that copy, not Rec before the Validate; (3) on a normal record xRec's filters follow Rec's (after Rec.SetRange, xRec.GetFilters shows the filter, in the same trigger and in later ones); on a temporary record xRec keeps its own filters; (4) a Modify(true) in a trigger opens its own call with its own copy; (5) a Modify or Modify(true) of Rec in a trigger of an Insert(true) before its row is written, on a normal table, while Rec holds the SystemId of a stored row, raises \"You cannot change the value of the SystemId field.\" (code 19@1438). Only while no record method but Validate, Get, Find, SetRange, Modify, CalcFields, TestField, Init, TransferFields, GetFilters, GetFilter, MarkedOnly, CurrentKey, Count, IsTemporary and RecordId, and no write of a whole record, ran on Rec since the call; after any other the call keeps main's answer. Measured shapes: Insert and Delete in every app layout of sets S, O1-O3, for a temporary record (set M) and nested (set N, frames refused); Modify and Rename only in set S (a normal record, the table and one extension in the app under test); Modify and Rename in other layouts and on temporary records are served by the same rule, which the Insert and Delete sets show does not depend on the layout. Not served (main's answer): Rec's filters in OnAfterRename after a SetRange in an earlier rename trigger; the acts of an OnBeforeInsertEvent or OnBeforeDeleteEvent subscriber are served as the same acts in a trigger, other methods there (FieldCaption, FieldName, TableCaption) refuse until corpus PR 1914 runs on BC.",
    tests: "No Microsoft test. Outside report: al-runner issue 6924 (a partner suite whose table extension triggers read xRec after acts on Rec).",
    probe: "Corpus PR 1912 (open), table-objects/extensions/xrec-rec-methods/ with the xapp-a..d folders: 1,984 cells (one act at one trigger position of the four operations, sets S, M, N, O1-O3), identical on a local BC 27.5, 28.5 and 29.0; corpus PR 1910 (open) for where the call may stand; corpus PR 1914 (open) for acts of an OnBeforeInsertEvent or OnBeforeDeleteEvent subscriber.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr1912:"XRT S Tests""#,
            r#"corpus-pr1912:"XRT M Tests""#,
            r#"corpus-pr1912:"XRT N Tests""#,
            r#"corpus-pr1912:"XRT O1 Tests""#,
            r#"corpus-pr1912:"XRT O2 Tests""#,
            r#"corpus-pr1912:"XRT O3 Ins Tests""#,
            r#"corpus-pr1912:"XRT O3 Del Tests""#,
        ],
        since: "2026-12-03",
    },
}
