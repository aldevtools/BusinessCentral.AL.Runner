CardStatementKeyMiss => {
    id: "card-statement-key-miss",
    assumed: "GoToKey or GoToRecord whose result is not used, for a key no row has, on a page of PageType Card without a repeater, without page triggers, not a part and with no field control that takes a procedure AutoFormatExpression from its table, raises The row does not exist on the TestPage. (TestRowNotFound).",
    tests: "al-runner pull request 11800.",
    probe: "Corpus pull request 2779 (open). The same answers on a local BC of the 28 series, minor 5 (2026-12-25).",
    awaiting: Awaiting {
        issues: &[7614],
        cases: &[
            r#"corpus-pr2779:"LT FFD GoTo Truncate"/CardGoTo_Edit"#,
            r#"corpus-pr2779:"LT FFD GoTo Truncate"/CardGoTo_EditTyped"#,
            r#"corpus-pr2779:"LT FFD GoTo Truncate"/CardGoTo_View"#,
            r#"corpus-pr2779:"LT FFD Miss After Delete"/Card_GoToKey_Edit_Lowercase"#,
            r#"corpus-pr2779:"LT FFD Miss After Delete"/Card_GoToKey_Lowercase"#,
            r#"corpus-pr2779:"LT FFD Miss After Delete"/Card_GoToKey_WrongType"#,
            r#"corpus-pr2779:"LT FFD Miss After Delete"/Card_GoToRecord_Stmt"#,
        ],
        since: "2026-12-25",
    },
}
