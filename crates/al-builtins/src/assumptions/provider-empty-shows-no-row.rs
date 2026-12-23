ProviderEmptyShowsNoRow => {
    id: "provider-empty-shows-no-row",
    assumed: "A part linked through a Provider part that shows no row (a Provider in the FactBoxes area without a stored or typed row, editable or not, or one in the Content area with no line that is in view mode or says Editable = false) shows no row, also where a stored row holds the blank value of a linked field, now or later: on a chain declared in the Content or FactBoxes area as on one a page extension added. A linked part in the FactBoxes area then takes no line: SetValue raises that the row does not exist. A Provider part that loaded no row answers No to First and GoToKey, and reads nothing, after a row was stored behind it, until its host moves. On a chain declared in the FactBoxes area or added by a page extension outside it, a linked part that is not a ListPart is refused.",
    tests: "No Microsoft test.",
    probe: "Corpus pull request 2515 (merged, not pinned yet), objects/page/properties/provider/ObjPlpProviderTests.Codeunit.al: a Card whose Provider part has no line, with a detail row stored under the blank value, per area of the two parts. Open corpus pull request 2546, ObjPlrProviderTests.Codeunit.al beside it: rows stored behind the Provider, writes on the linked part and rows stored later.",
    awaiting: Awaiting {
        issues: &[7748],
        cases: &[r#"corpus-pr2515:"OBJ PLP Provider Tests""#, r#"corpus-pr2546:"OBJ PLR Provider Tests""#],
        since: "2026-12-22",
    },
}
