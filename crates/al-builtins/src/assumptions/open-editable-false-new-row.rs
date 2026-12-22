OpenEditableFalseNewRow => {
    id: "open-editable-false-new-row",
    assumed: "`CurrPage.Editable(false)` in OnOpenPage of a Card, Document, List or ListPlus, on the new row of `OpenNew` or of a `RunPageMode = Create` action, or on the stored row that action shows when the page cannot insert, leaves `TestPage.Editable()` Yes and reads No for the controls, page-variable ones included. A StandardDialog that shows a stored row reads No for the page too. Flagged: a page-variable control read on such a row.",
    tests: "No Microsoft test.",
    probe: "Corpus PR @NEW@ (open), \"LT POM Tests\".",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[r#"corpus-pr@NEW@:"LT POM Tests""#],
        since: "2026-12-22",
    },
}
