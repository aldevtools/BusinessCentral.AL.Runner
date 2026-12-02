RecordLockTableTrueTrue => {
    id: "record-locktable-true-true",
    assumed: "Record.LockTable(true, true) raises the Wait = FALSE error (`The request to lock the <table name> table with a Wait parameter of FALSE is not supported.`, code AL:LockTableBadParm) before it changes anything, as literals or Boolean variables: the text names the table's bare name (not its caption, not its namespace), also for a temporary record and a table with DataPerCompany = false; asserterror, Codeunit.Run (false, the code kept) and a TryFunction catch it, and the record, its filters and its ReadIsolation stay as they were. Served for a table with an id below 2000000000 that states no TableType or TableType = Temporary (of the app under test, in a namespace, with a table extension or of a dependency app) and the platform tables Integer, Date and Company; outside a TryFunction whose result is used, inside a TryFunction called as a statement, and inside a used TryFunction (in the shape of locktable-in-used-try) only on a temporary record or a TableType = Temporary table. Every other shape keeps the refusal. (Pinned and not assumed: LockTable(false), (false, true), (false, false) and the RecordRef forms.)",
    tests: "No Microsoft test: al-runner issue 10059 (an outside report of Record.LockTable(true, true)).",
    probe: "Corpus pull request 1858 (open) at commit 7d9beca75: tests/al-language/record/crud/RcLockTableWait.al (17 tests: literals, filters, ReadIsolation, caption, DataPerCompany, temporary record, inside and outside a write transaction) and RcLockTableWaitShapes.al: Table_Norm :503, Table_NormTempVar :527, Table_Ext :551, Table_Spaced :575, Table_TempType :599, Table_Cust :623, Table_CustTempVar :647, Table_Currency :671, Table_Integer :695, Table_Date :719, Table_Company :743, Variables_Norm :794, Variables_Namespace_Customer :815, Variables_InsideWriteTransaction :835, Direct_TryFunction_Forms :846; green on a local BC 27.5, 28.5 and 29.0.",
    awaiting: Awaiting {
        issues: &[10059],
        cases: &[r#"corpus-pr1858:"LT RcLW LockTable Wait""#, r#"corpus-pr1858:"LT RcLWS Shapes""#],
        since: "2026-12-02",
    },
}
