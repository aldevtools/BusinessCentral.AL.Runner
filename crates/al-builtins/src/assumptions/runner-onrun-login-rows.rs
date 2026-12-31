RunnerOnRunLoginRows => {
    id: "runner-onrun-login-rows",
    assumed: "In the session runner 130450 runs its codeunits in after the hub's held login, BC rolls back a Modify that the OnRun trigger of a codeunit made to a row the login wrote when that codeunit ends, with or without a Commit() in OnRun and also beside a Delete, a Rename and an Insert: the next codeunit reads the login's values. An OnRun that changes a table the login wrote and also a table it did not write has its rows in both rolled back, with or without a Commit(): the next codeunit reads the rows from before that OnRun, and none it inserted. The mark goes to the tests of the later codeunits that touch a table with a modified row, and after an OnRun that changed both kinds of table to those that touch any table it changed.",
    tests: "No Microsoft test. Local Business Central of the 28 series, minor 5: a standalone app with the login and the tests of the probe, 17 of 17 as asserted.",
    probe: "Corpus PR 2801 (open, branch joined-full-run-3), tests/al-language-held-state/HeldStateOnRunRows.al: a Modify (HLSR_Modify_Next), a Modify with Commit() (HLSR_ModifyCommit_Next), ModifyAll with Commit() (HLSR_ModifyAll_Next), Modify, Delete, Rename and Insert in one OnRun with Commit() (HLSR_Mixed_Next), and a Modify of a login row beside a Modify and an Insert in a table the login did not write, without Commit() (HLSR_Tables_Next_Login, HLSR_Tables_Next_Other) and with it (HLSR_TablesCommit_Next_Login, HLSR_TablesCommit_Next_Other).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2801:"HLSR R Modify"/HLSR_Modify_Next"#, r#"corpus-pr2801:"HLSR R Modify Commit"/HLSR_ModifyCommit_Next"#, r#"corpus-pr2801:"HLSR R ModifyAll"/HLSR_ModifyAll_Next"#, r#"corpus-pr2801:"HLSR R Mixed"/HLSR_Mixed_Next"#, r#"corpus-pr2801:"HLSR R Tables"/HLSR_Tables_Next_Login"#, r#"corpus-pr2801:"HLSR R Tables"/HLSR_Tables_Next_Other"#, r#"corpus-pr2801:"HLSR R Tables Commit"/HLSR_TablesCommit_Next_Login"#, r#"corpus-pr2801:"HLSR R Tables Commit"/HLSR_TablesCommit_Next_Other"#],
        since: "2026-12-25",
    },
}
