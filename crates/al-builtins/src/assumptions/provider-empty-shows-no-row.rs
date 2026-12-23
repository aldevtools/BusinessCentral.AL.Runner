ProviderEmptyShowsNoRow => {
    id: "provider-empty-shows-no-row",
    assumed: "A part linked through a Provider part that shows no row (a Provider in FactBoxes with no line or on its own blank line, or one in the Content area with no line that is in view mode or says Editable = false) shows no row, also where a stored row holds the blank value of a linked field: on a chain declared in the Content area or added by a page extension to the FactBoxes area as on the others.",
    tests: "No Microsoft test.",
    probe: "Open corpus pull request 2515, objects/page/properties/provider/ObjPlpProviderTests.Codeunit.al: a Card whose Provider part has no line, with a detail row stored under the blank value, per area of the two parts.",
    awaiting: Awaiting {
        issues: &[7748],
        cases: &[r#"corpus-pr2515:"OBJ PLP Provider Tests""#],
        since: "2026-12-22",
    },
}
