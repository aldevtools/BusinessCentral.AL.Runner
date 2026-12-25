HubLoginLaterRunners => {
    id: "hub-login-later-runners",
    assumed: "In the session runner 130450 runs its codeunits in after the hub's held login, rows that the OnRun trigger of a codeunit wrote stay for the later codeunits when that OnRun changed no table the login wrote. Business Central has them gone and keeps the rows the discovery pass wrote (issue 11837), so what differs is the session id in a row. The tests of the later codeunits carry the mark when such a table is touched and the session's id is read, each by the test or by the OnRun of its codeunit.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2801 (open, branch joined-full-run-3), tests/al-language-held-state/HeldStateOnRunRows.al: the same kind of table, changed by an OnRun that changes a table the login wrote too, holds the rows from before that OnRun (HLSR_Tables_Next_Other).",
    awaiting: Awaiting {
        issues: &[11837],
        cases: &[r#"corpus-pr2801:"HLSR R Tables"/HLSR_Tables_Next_Other"#],
        since: "2026-12-25",
    },
}
