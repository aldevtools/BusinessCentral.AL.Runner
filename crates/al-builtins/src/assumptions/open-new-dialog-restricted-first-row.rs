OpenNewDialogRestrictedFirstRow => {
    id: "open-new-dialog-restricted-first-row",
    assumed: "`TestPage.OpenNew()` of a StandardDialog or NavigatePage over a source table that says `InsertAllowed = false` or `ModifyAllowed = false`, and is not `Editable = false`, opens on the first row of the page's view in Edit mode, with no `New - ` in its caption. Flagged: such an open.",
    tests: "No Microsoft test. The reporter of al-runner issues 10768, 10770 and 10776 measured parts of it on all three BC majors the corpus CI runs.",
    probe: "Corpus PR @NEW@ (open), \"LT POM Tests\".",
    awaiting: Awaiting {
        issues: &[10768],
        cases: &[
            r#"corpus-pr@NEW@:"LT POM Tests""#,
        ],
        since: "2026-12-22",
    },
}
