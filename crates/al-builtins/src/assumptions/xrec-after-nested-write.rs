XrecAfterNestedWrite => {
    id: "xrec-after-nested-write",
    assumed: "A field OnValidate trigger of a table that a Record.Validate of a codeunit procedure or OnRun nested in the Validate of another field of the same record, and that renames the record, reads the Rename's xRec (the record before the Rename) as its own xRec until it ends (al-vm records/running_call_xrec.rs `rename_in_nested_trigger`). The facts: the table's outer field OnValidate called the codeunit directly, with Rec by var; the two Validates are the only two of Rec, both from AL; the buffer was a Get of a row the open transaction inserted and wrote nothing to when the outer Validate started; the table has one key field and neither field is it; and the Rename is the one record method and the one store write since then. Every other caller of a Rename keeps main's xRec. The xRec of a table procedure is xrec-innermost-operation's.",
    tests: "al-runner issue 10219, from an outside reporter's suite (Purchase Line chains). The evidence is the probe below, green on real BC.",
    probe: "corpus PR 1885 at 4c2b1a54a (merged on corpus master as 0bab460741, not pinned yet; the same values on the latest minor of each supported major), record/validate/XRecValidateSteps.al: Inner_Modify :416, Inner_Rename :442, Inner_Delete :455 (the table procedure assigns a record of the table with the same key to Rec first), Inner_Modify_NoWrite :468 and Inner_Rename_NoWrite :494 (no write in the table procedure); the field triggers :33-63, the table procedure :100-155, the codeunit :218-225, the run :246-272. In every cell the outer xRec at the table procedure, its subscriber and the end of the outer trigger is the record as the outer Validate started.",
    awaiting: Awaiting {
        issues: &[10219],
        cases: &[r#"corpus-pr1885:"LT XHC Steps Tests""#],
        since: "2026-12-03",
    },
}
