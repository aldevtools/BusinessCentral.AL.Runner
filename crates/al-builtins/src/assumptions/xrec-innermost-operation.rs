XrecInnermostOperation => {
    id: "xrec-innermost-operation",
    assumed: "A procedure of a table or of one of its table extensions called on a record variable reads the xRec of the innermost Validate, Insert, Modify, Delete or Rename that runs on that variable, whatever code calls the procedure and however deep (al-vm records/innermost_operation.rs). What the procedure writes to xRec stays for later reads and for the running trigger. A Validate that the table's or an extension's own code nests on the variable has the outer operation's xRec; one that a codeunit or a subscriber nests, and a nested Modify, has its own, and afterwards the outer one is back. A nested Insert, Delete or Rename, a Validate nested by the OnValidate of an extension's own field, and three operations on one variable refuse a read of xRec.",
    tests: "al-runner issue 6924, from an outside reporter's suite. The evidence is the probe below, green on real BC.",
    probe: "corpus PR 2671 at 3ecda5a41f (open), objects/table/xrec-procedures/XRecProcTests.Codeunit.al, codeunit \"LT XTP Tests\" (66 cells of a matrix of 1036, no cell against the rule)",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2671:"LT XTP Tests""#],
        since: "2026-12-24",
    },
}
