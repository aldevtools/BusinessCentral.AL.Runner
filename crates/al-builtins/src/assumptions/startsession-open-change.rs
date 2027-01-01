StartsessionOpenChange => {
    id: "startsession-open-change",
    assumed: "Under Disabled test isolation, StartSession in the test session runs while the open transaction holds changed rows that are not committed. Served when the code that starts the session is the test codeunit's own, and that transaction changed one row of each table by Insert, Modify or Delete of a Record, after one Get of that row by its primary key as its only read of the table, holds no lock, and each changed table has no table trigger, table extension, event subscriber, Blob or Media field. The session then starts at once and runs to its end. In its codeunit, before a Commit, a rollback or a SelectLatestVersion of its own, a Get of the changed row by its primary key and SessionSettings.Init answer the row as it was before the change, or no row when there was none. A Commit of the starter afterwards keeps its change, a rollback takes it back, and what the session committed stays. Served for the function, the statement and a call with a Timeout, and for a session that fails with Error. Both Gets are on a record with no filter, mark, load fields, ReadIsolation or security filter set, and CurrentTransactionType is the default. SessionSettings.Init is served when the change leaves profile and company of the User Personalization row as they were (no row counts as blank ones). Refused: every other read or write of a changed table in the session, a record handed over, another company, and a start from a started session.",
    tests: "No Microsoft test. Measured on a local BC of the 28 series minor 5 only: the standalone form of the probe.",
    probe: "Corpus PR 3267 (open), a session started while the starter holds an uncommitted change. Corpus PR 3215 (open), SessionSettings.Init in that state.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr3215:"LT SSI Tests"/SessionSettings_Init_StarterChangeUncommitted_StartedSessionReadsTheOldRow"#,
            r#"corpus-pr3267:"LT SOC Tests"/Modify_Get_Commit"#,
            r#"corpus-pr3267:"LT SOC Tests"/Delete_Get_Rollback"#,
            r#"corpus-pr3267:"LT SOC Tests"/GetInsert_Get_Commit"#,
            r#"corpus-pr3267:"LT SOC Tests"/TwoTables_Both_Commit"#,
            r#"corpus-pr3267:"LT SOC Tests"/PersModify_InitThenGet"#,
            r#"corpus-pr3267:"LT SOC Tests"/Modify_SessionFailsAfterCommit"#,
        ],
        since: "2027-01-01",
    },
}
