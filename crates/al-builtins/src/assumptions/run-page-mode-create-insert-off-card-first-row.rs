RunPageModeCreateInsertOffCardFirstRow => {
    id: "run-page-mode-create-insert-off-card-first-row",
    assumed: "An action with `RunPageMode = Create` (no RunPageOnRec, RunPageLink or RunPageView) whose target is a Card over a source table that says `InsertAllowed = false`, with no Editable, no ModifyAllowed and no page extension, and that a `TestPage.Trap()` of the test catches, opens on the first row of the page's view, editable, as OpenEdit does. Flagged: such a run. A target answered by a handler, another page type, a page extension and other properties keep the new record.",
    tests: "No Microsoft test. The reporter of al-runner issue 10776 measured it on all three BC majors the corpus CI runs.",
    probe: "Corpus PR 2212 (open), tests/al-language/pages/properties/OpenNewReadOnlyNeighbours.al, \"LT ONX Tests\": RunPageModeCreate_InsOffCard_TwoRows.",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[r#"corpus-pr2212:"LT ONX Tests"/RunPageModeCreate_InsOffCard_TwoRows"#],
        since: "2026-12-13",
    },
}
