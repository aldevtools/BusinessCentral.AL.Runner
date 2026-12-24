OpenViewEditablePageTypes => {
    id: "open-view-editable-page-types",
    assumed: "A Worksheet, StandardDialog or NavigatePage that `TestPage.OpenView()` opened is editable as after OpenEdit: `Editable()` of the page and its controls reads what the page, its code and its controls say. Flagged: only a read whose answer differs from a view page's.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2511 (open), testpage/open-modes/, \"PAG OMb ByPageType\", \"PAG OMe EmptyAndView\".",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[
            r#"corpus-pr2511:"PAG OMb ByPageType""#,
            r#"corpus-pr2511:"PAG OMe EmptyAndView""#,
        ],
        since: "2026-12-22",
    },
}
