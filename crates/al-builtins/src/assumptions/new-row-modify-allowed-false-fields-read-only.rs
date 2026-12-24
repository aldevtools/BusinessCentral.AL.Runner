NewRowModifyAllowedFalseFieldsReadOnly => {
    id: "new-row-modify-allowed-false-fields-read-only",
    assumed: "On a Card, Document, List or ListPlus over a source table that says `ModifyAllowed = false` (its own property, or one page extension's; no host, not modal) the new row that `TestPage.OpenNew()` started reads its field controls as not editable while the page reads Editable() Yes, with or without parts; so does the new row `New()` starts on a Card without parts that the test opened with OpenEdit, and the new row of a Create action's Card that a `Trap()` caught. Flagged: such a read. A new line of a List, a page a handler answers and a Document or List after New() keep the fields editable.",
    tests: "No Microsoft test. The reporter of al-runner issue 10768 measured it on all three BC majors the corpus CI runs.",
    probe: "Corpus PR 2208 (open), OpenNewReadOnlyCard.al, \"LT ONR Tests\": OpenNew_ModOffCard_TwoRows. Corpus PR 2212 (open), OpenNewReadOnlyNeighbours.al, \"LT ONX Tests\": OpenNew_ModOffDoc_TwoRows, OpenNew_ModOffList_TwoRows, OpenNew_ExtModOffCard_TwoRows, OpenNew_ModOffCard_Empty, OpenEdit_ModOffCard_New.",
    awaiting: Awaiting {
        issues: &[10768],
        cases: &[
            r#"corpus-pr2208:"LT ONR Tests"/OpenNew_ModOffCard_TwoRows"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenNew_ModOffDoc_TwoRows"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenNew_ModOffList_TwoRows"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenNew_ExtModOffCard_TwoRows"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenNew_ModOffCard_Empty"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenEdit_ModOffCard_New"#,
        ],
        since: "2026-12-13",
    },
}
