ProviderEmptyShowsNoRow => {
    id: "provider-empty-shows-no-row",
    assumed: "A part linked through a Provider part that shows no row (a Provider in the FactBoxes area without a stored or typed row, editable or not, or one in the Content area with no line that is in view mode or says Editable = false) shows no row, also where a stored row holds the blank value of a linked field, now or later: on a chain declared in the Content or FactBoxes area as on one a page extension added. A linked part in the FactBoxes area then takes no line: SetValue raises that the row does not exist. A line New() started on a Provider passes its row in every area. A repeater Provider part that loaded no row, with a row stored behind it since, answers No to First, Last, Next, Previous, GoToKey, GoToRecord and Find, and reads nothing, until its host moves; in the Content area, editable and on its own blank line, Last keeps the path of any part there. A CardPart Provider finds that row with First, GoToKey and GoToRecord. Refused in the FactBoxes area: Last or Next on a CardPart Provider with a row stored behind it, First or GoToKey on one with none; a SetValue on a new line of a linked part that a page extension added outside FactBoxes; and a read-only repeater Provider left without a row while a linked CardPart holds a typed value.",
    tests: "No Microsoft test.",
    probe: "Corpus pull request 2515 (merged, not pinned yet), objects/page/properties/provider/ObjPlpProviderTests.Codeunit.al: a Card whose Provider part has no line, with a detail row stored under the blank value, per area of the two parts. Open corpus pull request 2546, ObjPlrProviderTests.Codeunit.al beside it: rows stored behind the Provider, writes on the linked part and rows stored later.",
    awaiting: Awaiting {
        issues: &[7748],
        cases: &[r#"corpus-pr2515:"OBJ PLP Provider Tests""#, r#"corpus-pr2546:"OBJ PLR Provider Tests""#],
        since: "2026-12-22",
    },
}
