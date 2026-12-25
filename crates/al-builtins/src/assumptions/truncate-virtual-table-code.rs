TruncateVirtualTableCode => {
    id: "truncate-virtual-table-code",
    assumed: "The error of a Truncate on the Integer or AllObj table (The table does not support truncation.) has the code DB:Ok, raised or left by a call whose result is used, inside a TryFunction or not. Marked where GetLastErrorCode reads it.",
    tests: "al-runner pull request 11800.",
    probe: "Corpus pull request 2779 (open). The same answers on a local BC of the 28 series, minor 5 (2026-12-25).",
    awaiting: Awaiting {
        issues: &[11182],
        cases: &[
            r#"corpus-pr2779:"LT FFD GoTo Truncate"/AllObj_Outside_Stmt"#,
            r#"corpus-pr2779:"LT FFD GoTo Truncate"/AllObj_Outside_Used"#,
            r#"corpus-pr2779:"LT FFD GoTo Truncate"/AllObj_Try_Stmt"#,
            r#"corpus-pr2779:"LT FFD GoTo Truncate"/AllObj_Try_Used"#,
            r#"corpus-pr2779:"LT FFD GoTo Truncate"/Integer_Outside_Stmt"#,
            r#"corpus-pr2779:"LT FFD GoTo Truncate"/Integer_Outside_Used"#,
            r#"corpus-pr2779:"LT FFD GoTo Truncate"/Integer_Try_Stmt"#,
            r#"corpus-pr2779:"LT FFD GoTo Truncate"/Integer_Try_Used"#,
        ],
        since: "2026-12-25",
    },
}
