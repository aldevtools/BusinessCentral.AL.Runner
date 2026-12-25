RunnerOnRunLoginRows => {
    id: "runner-onrun-login-rows",
    assumed: "In the session runner 130450 runs its codeunits in after the hub's held login, BC rolls back a Modify that the OnRun trigger of a codeunit made to a row the login wrote when that codeunit ends, with or without a Commit() in OnRun and also beside a Delete, a Rename and an Insert: the next codeunit reads the login's values. The mark goes to the tests of the later codeunits that touch a table with such a row. A test that touches a login table also carries it where the OnRun changed a table the login did not write as well: there the runner does not roll the login rows back, so the test can read a value BC does not give.",
    tests: "No Microsoft test. Local Business Central of the 28 series, minor 5: a standalone app with the login and the tests of the probe.",
    probe: "Corpus PR 2801 (open, branch joined-full-run-3), HeldStateOnRunRows.al, to be added to its app tests/al-language-held-state: a Modify (HLSR_Modify_Next), a Modify with Commit() (HLSR_ModifyCommit_Next), ModifyAll with Commit() (HLSR_ModifyAll_Next), and Modify, Delete, Rename and Insert in one OnRun (HLSR_Mixed_Next). Still to measure: an OnRun that changes a login table and a table the login did not write.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2801:"HLSR R Modify"/HLSR_Modify_Next"#, r#"corpus-pr2801:"HLSR R Modify Commit"/HLSR_ModifyCommit_Next"#, r#"corpus-pr2801:"HLSR R ModifyAll"/HLSR_ModifyAll_Next"#, r#"corpus-pr2801:"HLSR R Mixed"/HLSR_Mixed_Next"#],
        since: "2026-12-25",
    },
}
