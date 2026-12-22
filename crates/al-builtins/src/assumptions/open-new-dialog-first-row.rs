OpenNewDialogFirstRow => {
    id: "open-new-dialog-first-row",
    assumed: "`TestPage.OpenNew()` of a StandardDialog or NavigatePage over a source table that does not say `Editable = false` opens as OpenEdit does, on the first row of its view, whatever `InsertAllowed` and `ModifyAllowed` say. Flagged: such an open.",
    tests: "No Microsoft test.",
    probe: "Corpus PR @NEW@ (open), \"LT POM Tests\".",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[r#"corpus-pr@NEW@:"LT POM Tests""#],
        since: "2026-12-22",
    },
}
