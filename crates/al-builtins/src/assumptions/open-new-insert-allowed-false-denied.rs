OpenNewInsertAllowedFalseDenied => {
    id: "open-new-insert-allowed-false-denied",
    assumed: "`TestPage.OpenNew()` of a Card, Document or List over a source table that says `InsertAllowed = false` (its own property, or one page extension's), with Editable and ModifyAllowed true or absent, no part control, no host, not modal, fails after OnInit and OnOpenPage with `Sorry, the current permissions prevented the action. (Page <id> <name> Insert: <app>)`, code DB:ClientInsertDenied, over an empty table too; the TestPage stays closed and no row is read. Flagged: such an open. InsertAllowed = false together with ModifyAllowed = false, a page with parts and another page type keep the new record.",
    tests: "No Microsoft test. The reporter of al-runner issue 10768 measured it on all three BC majors the corpus CI runs.",
    probe: "Corpus PR 2208 (open), OpenNewReadOnlyCard.al, \"LT ONR Tests\": OpenNew_InsOffCard_TwoRows. Corpus PR 2212 (open), OpenNewReadOnlyNeighbours.al, \"LT ONX Tests\": OpenNew_InsOffDoc_TwoRows, OpenNew_InsOffList_TwoRows, OpenNew_InsOffTrigCard_TwoRows, OpenNew_ExtInsOffCard_TwoRows, OpenNew_InsOffCard_Empty.",
    awaiting: Awaiting {
        issues: &[10768],
        cases: &[
            r#"corpus-pr2208:"LT ONR Tests"/OpenNew_InsOffCard_TwoRows"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenNew_InsOffDoc_TwoRows"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenNew_InsOffList_TwoRows"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenNew_InsOffTrigCard_TwoRows"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenNew_ExtInsOffCard_TwoRows"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenNew_InsOffCard_Empty"#,
        ],
        since: "2026-12-13",
    },
}
