ListNewLineExtraCodeCodedArrayElementControl => {
    id: "list-new-line-extra-code-coded-array-element-control",
    assumed: "A List page of the page-with-code shape with other code (list-new-line-extra-code-coded, with the properties of list-new-line-extra-code-coded-page-properties) that also has a read-only field control bound to exactly an element of an array of Text (of any length) of the page at a constant index, with ApplicationArea, Editable = false, and a CaptionClass that calls nothing or a ToolTip or both. The open, the landing, the refresh and the later steps run as on the page without it, and the control shows the element as the page's triggers set it. The page is flagged from its open on. An editable control (no Editable = false), a binding with a variable index, through a call or with any other expression of the element (a comparison), an array of another type, and another property (a Caption) or trigger keep the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 9655, its item on a field control bound to an array element (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1693 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedArrayElementControl.al, the cells :688-800, 6 tests: the repro of the item :688, the control without its CaptionClass :702, the element set in OnAfterGetRecord, shown as Resolved :716, the control with a ToolTip :772, both arrays of Text[30] :786, both :800; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9655],
        cases: &[r#"corpus-pr1693:"LT NZ7 Tests""#],
        since: "2026-11-29",
    },
}
