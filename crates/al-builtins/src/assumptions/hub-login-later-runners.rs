HubLoginLaterRunners => {
    id: "hub-login-later-runners",
    assumed: "In the session runner 130450 runs its codeunits in after the hub's held login, rows that the OnRun trigger of a codeunit wrote stay for the later codeunits when that OnRun changed no table the login wrote. Business Central has them gone (issue 11837). The tests of the later codeunits that touch such a table carry the mark.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2801 (open, branch joined-full-run-3), tests/al-language-held-state/HeldStateOnRunRows.al: the same kind of table, changed by an OnRun that changes a table the login wrote too, holds the rows from before that OnRun (HLSR_Tables_Next_Other). Still to measure: an OnRun that changes only a table the login did not write, read by a test that does not filter on the session id.",
    awaiting: Awaiting {
        issues: &[11837],
        cases: &[r#"corpus-pr2801:"HLSR R Tables"/HLSR_Tables_Next_Other"#],
        since: "2026-12-25",
    },
}
