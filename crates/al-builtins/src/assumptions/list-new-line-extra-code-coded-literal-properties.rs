ListNewLineExtraCodeCodedLiteralProperties => {
    id: "list-new-line-extra-code-coded-literal-properties",
    assumed: "A List page of the page-with-code shape with other code (list-new-line-extra-code-coded, with the properties of list-new-line-extra-code-coded-page-properties) whose field controls bound to a field of Rec, with or without an OnValidate of their own, also carry Editable = true, Visible = false or Style = None, each as a literal, also on a page with a SourceTableView that sorts (list-new-line-extra-code-coded-sorted-view-page-properties), with the whole set of its page properties or none of them. The open, the landing, the refresh and the later steps run as on the page without them; a control whose Visible is the literal false is not on the test page, so a read of it raises the field-not-found error. The page is flagged from its open on. A SetValue into a control that carries one of these literals (the landing control, the later control) is refused. These literals on a control bound to a variable or on a control with a TableRelation (on a sorted page too), and another literal or value form of these properties, keep the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 9655 (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1692 (merged at 7a22983b, not pinned yet), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLiteralProperties.al, the cells :826-878, 4 tests: both controls of the repro of the item of 9655 :826, Editable = true alone :840, Style = None alone :854, Visible = false alone on a control the test does not read :868; green on a local Business Central 29.1 container, 3 runs of 3. With an OnValidate on the controls that carry the literals: corpus pull request 1754 (merged at 00ce4f82, not pinned yet), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLiteralPropertiesValidate.al, the same 4 cells :871-913; green on a local Business Central 29.1 container, 3 runs of 3. With a sorted view: corpus pull request 1847 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewLiteralProperties.al, 13 tests: the cells of 1692 with the view :855-897 and of 1754 with the view :1891-1933, and the page with every property kind of ListNewLineExtraCodeCodedSortedViewPageProperties.al with each literal shape of the two files before its Value control: the Remark pair (the repro of 10024) :2591, Editable = true alone :2605, Style = None alone :2619, Visible = false alone :2633, the pair with an OnValidate of its own :2647; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9655, 10024],
        cases: &[
            r#"corpus-pr1692:"LT NZ6 Tests""#,
            r#"corpus-pr1754:"LT NY2 Tests""#,
            r#"corpus-pr1847:"LT NS6 Tests""#,
            r#"corpus-pr1847:"LT NS7 Tests""#,
            r#"corpus-pr1847:"LT NS8 Tests""#,
        ],
        since: "2026-11-29",
    },
}
