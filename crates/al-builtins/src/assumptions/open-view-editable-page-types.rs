OpenViewEditablePageTypes => {
    id: "open-view-editable-page-types",
    assumed: "A Worksheet, StandardDialog or NavigatePage that `TestPage.OpenView()` opened is editable as after OpenEdit: `Editable()` of the page and its controls reads what the page, its code and its controls say. Flagged: such a read.",
    tests: "No Microsoft test.",
    probe: "Corpus PR @NEW@ (open), \"LT POM Tests\".",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[r#"corpus-pr@NEW@:"LT POM Tests""#],
        since: "2026-12-22",
    },
}
