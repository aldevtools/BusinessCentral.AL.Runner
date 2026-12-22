ReadonlyPageVariableControlPageTypes => {
    id: "readonly-page-variable-control-page-types",
    assumed: "A page-variable control of a Document, ListPlus, Worksheet, StandardDialog or NavigatePage that says `Editable = false` reads `Editable()` No, as on a List or a Card. Flagged: such a read.",
    tests: "No Microsoft test.",
    probe: "Corpus PR @NEW@ (open), \"LT POM Tests\".",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[r#"corpus-pr@NEW@:"LT POM Tests""#],
        since: "2026-12-22",
    },
}
