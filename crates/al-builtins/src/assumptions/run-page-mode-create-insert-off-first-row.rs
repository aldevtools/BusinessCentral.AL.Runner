RunPageModeCreateInsertOffFirstRow => {
    id: "run-page-mode-create-insert-off-first-row",
    assumed: "An action with `RunPageMode = Create` whose target is a Card, Document, List, ListPlus, StandardDialog or NavigatePage over a source table that says `InsertAllowed = false` (its own property or one page extension's), whatever else the page says, opens as OpenEdit does: on the record RunPageOnRec or RunPageLink hands it, else the first row of its view, editable unless the page or its code says otherwise. `Caption()` has `New - ` in front, except on a NavigatePage. A Worksheet refuses the Create view mode. Flagged: such a run.",
    tests: "No Microsoft test. The reporter of al-runner issues 10768, 10770 and 10776 measured parts of it on all three BC majors the corpus CI runs.",
    probe: "Corpus PR 2227 (merged), RunPageModeCreateInsertDenied.al, \"LT RCI Tests\" (31 cells). Corpus PR 2511 (open), testpage/open-modes/, \"PAG OMa PresetsAndCreate\", \"PAG OMb ByPageType\".",
    awaiting: Awaiting {
        issues: &[10768, 10770, 10776],
        cases: &[
            r#"corpus-pr2227:"LT RCI Tests""#,
            r#"corpus-pr2511:"PAG OMa PresetsAndCreate""#,
            r#"corpus-pr2511:"PAG OMb ByPageType""#,
        ],
        since: "2026-12-22",
    },
}
