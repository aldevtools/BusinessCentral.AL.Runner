XrecInnermostOperation => {
    id: "xrec-innermost-operation",
    assumed: "A procedure of a table or of one of its table extensions called on a record variable reads the xRec of the innermost Validate, Insert, Modify, Delete or Rename that runs on that variable, whatever code calls the procedure and however deep the operations nest (al-vm records/innermost_operation.rs). That xRec is Rec as it was when the operation was called; in a row of DeleteAll(true) the row as read. What the procedure writes to xRec stays for later reads and for the running trigger. A Validate that the table's or an extension's own code nests on the variable has the xRec of the operation around it; one that other code nests, and every nested Insert, Modify, Delete or Rename, has its own. When a nested operation returns, the xRec around it is back; after a nested Rename the xRec directly around it holds the Rename's xRec, one further out does not. Not measured: a Validate that a codeunit nests in an insert or delete trigger of a table extension, DeleteAll(false) (a read refuses), the triggers of a page.",
    tests: "al-runner issue 6924, from an outside reporter's suite. The evidence is the probe below, green on real BC.",
    probe: "corpus PR 2671 at 3eae13e4d8 (open), objects/table/xrec-procedures/: XRecMatrixTests.Codeunit.al, codeunit \"LT XMX Tests\" (192 cells: every pair of the five operations nested by own code and by a codeunit, chains of 3 and 5, a nested Rename, the six insert and delete triggers of an extension with a nested Validate, the rows of DeleteAll(true), the callers); XRecProcTests.Codeunit.al, codeunit \"LT XTP Tests\" (66 cells); XRecNestOpTests.Codeunit.al, codeunit \"LT XNO Tests\"; and corpus PR 1885 (merged, not pinned), record/validate/XRecValidateSteps.al Inner_Rename :442, Inner_Rename_NoWrite :494",
    awaiting: Awaiting {
        issues: &[6924, 10219],
        cases: &[r#"corpus-pr2671:"LT XMX Tests""#, r#"corpus-pr2671:"LT XTP Tests""#, r#"corpus-pr2671:"LT XNO Tests""#, r#"corpus-pr1885:"LT XHC Steps Tests""#],
        since: "2026-12-24",
    },
}
