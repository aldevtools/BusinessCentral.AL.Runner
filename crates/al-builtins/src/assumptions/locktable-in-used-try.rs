LockTableInUsedTry => {
    id: "locktable-in-used-try",
    assumed: "Record.LockTable and RecordRef.LockTable inside a TryFunction whose result is used, on a record that is not temporary, raise TryFunctionWrite (code TryFunctionWrite) with every argument form, also () and (true), before the Wait check; the try does not trap the error. Its text names the call stack and is not pinned: a read of it refuses. Served only for a table with an id below 2000000000 that states no TableType (of the app under test, in a namespace, with a table extension or of a dependency app) and the platform tables Integer, Date and Company; only when the innermost used TryFunction began with no Codeunit.Run, TestPage operation, report or XmlPort on the stack and none began inside it, writes inside a TryFunction are denied (the default of a BC container), outside install code, under TransactionModel AutoCommit and with no XmlPort export started in a try. Every other shape keeps main's answer. A TryFunction called as a statement does not raise it.",
    tests: "No Microsoft test: al-runner issue 10059 (an outside report of Record.LockTable(true, true)).",
    probe: "Corpus pull request 1858 (open), tests/al-language/record/crud/RcLockTableWaitShapes.al at commit 7d9beca75: Table_Norm :503, Table_Ext :551, Table_Spaced :575, Table_Cust :623, Table_Currency :671, Table_Integer :695, Table_Date :719, Table_Company :743 (`rec try`, `ref try`), Variables_Norm :794, Direct_TryFunction_Forms :846; green on a local BC of each major the corpus CI runs, with no difference between them.",
    awaiting: Awaiting {
        issues: &[10059],
        cases: &[r#"corpus-pr1858:"LT RcLWS Shapes""#],
        since: "2026-12-02",
    },
}
