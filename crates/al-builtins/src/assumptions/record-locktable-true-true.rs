RecordLockTableTrueTrue => {
    id: "record-locktable-true-true",
    assumed: "Record.LockTable(true, true) raises the Wait = FALSE error (`The request to lock the <table name> table with a Wait parameter of FALSE is not supported.`, code AL:LockTableBadParm) before it changes anything: the text names the table's name (not its caption), also for a temporary record and a table with DataPerCompany = false; the error is catchable, and the record, its filters and its ReadIsolation stay as they were. Served only for a table declared in an app (id below 2000000000) with no TableType property, while no TryFunction is on the call stack; every other shape keeps the refusal. (Pinned and not assumed: LockTable(false), (false, true), (false, false) and the RecordRef forms.)",
    tests: "No Microsoft test: al-runner issue 10059 (an outside report of Record.LockTable(true, true)).",
    probe: "Corpus pull request 1858 (open), tests/al-language/record/crud/RcLockTableWait.al, 17 tests, at commit 84c70c52f; green on a local BC of each major the corpus CI runs.",
    awaiting: Awaiting {
        issues: &[10059],
        cases: &[r#"corpus-pr1858:"LT RcLW LockTable Wait""#],
        since: "2026-12-02",
    },
}
