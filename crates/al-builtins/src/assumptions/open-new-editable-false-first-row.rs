OpenNewEditableFalseFirstRow => {
    id: "open-new-editable-false-first-row",
    assumed: "`TestPage.OpenNew()` of a Card, Document, List, ListPlus, StandardDialog or NavigatePage over a source table that says `Editable = false` (its own property, or one page extension's; no host, not modal) opens on the first row of the page's view as OpenView does, with the triggers of OpenView and no OnNewRecord, whatever `InsertAllowed`, `ModifyAllowed`, `CardPageId`, `DelayedInsert`, a temporary source table, a SourceTableView, a part or the page's code say; over an empty table it shows blank values. Flagged: such an open, except a List with a SourceTableView (pinned by Y41SelectionAfterClose.al:295). A page that is read-only only by `CurrPage.Editable`, another page type and an Editable that is an expression keep the new record.",
    tests: "No Microsoft test. The reporter of al-runner issues 10768 and 10776 measured it on all three BC majors the corpus CI runs.",
    probe: "Corpus PR 2208 (open), tests/al-language/pages/opennew-findrecord/OpenNewReadOnlyCard.al, codeunit \"LT ONR Tests\": OpenNew_RoCard_TwoRows, OpenNew_RoDoc_TwoRows, OpenNew_RoList_TwoRows. Corpus PR 2212 (open), tests/al-language/pages/properties/OpenNewReadOnlyNeighbours.al, codeunit \"LT ONX Tests\": the OpenNew_Ro* tests.",
    awaiting: Awaiting {
        issues: &[10768, 10776],
        cases: &[
            r#"corpus-pr2208:"LT ONR Tests"/OpenNew_RoCard_TwoRows"#,
            r#"corpus-pr2208:"LT ONR Tests"/OpenNew_RoDoc_TwoRows"#,
            r#"corpus-pr2208:"LT ONR Tests"/OpenNew_RoList_TwoRows"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenNew_RoInsOnCard_TwoRows"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenNew_RoTrigCard_TwoRows"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenNew_ExtRoCard_TwoRows"#,
            r#"corpus-pr2212:"LT ONX Tests"/OpenNew_RoTempCard_TwoRows"#,
        ],
        since: "2026-12-13",
    },
}
