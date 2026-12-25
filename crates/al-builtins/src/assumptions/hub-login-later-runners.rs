HubLoginLaterRunners => {
    id: "hub-login-later-runners",
    assumed: "In the session runner 130450 runs its codeunits in after the hub's held login, what the OnRun trigger of a codeunit does to the rows of a table stays for the later codeunits when that OnRun changed no table the login wrote. After an Insert, Business Central has the row gone and keeps the row the discovery pass inserted, so what differs is the session id in a row. What it has after a Modify, a Delete or a Rename is not measured (all four are open in issue 11837). In the later codeunits every test that reads the session's id carries the mark, also when it touches no such table, and so does every test of a codeunit whose OnRun reads the id.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2801 (open, branch joined-full-run-3), tests/al-language-held-state/HeldStateOnRunRows.al: the same kind of table, changed by an OnRun that changes a table the login wrote too, holds the rows from before that OnRun (HLSR_Tables_Next_Other).",
    awaiting: Awaiting {
        issues: &[11837],
        cases: &[r#"corpus-pr2801:"HLSR R Tables"/HLSR_Tables_Next_Other"#],
        since: "2026-12-25",
    },
}
