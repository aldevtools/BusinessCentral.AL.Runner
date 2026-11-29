ListNewLineExtraCodeCodedArrayElementControl => {
    id: "list-new-line-extra-code-coded-array-element-control",
    assumed: "A List page of the page-with-code shape with other code (list-new-line-extra-code-coded, with the properties of list-new-line-extra-code-coded-page-properties) that also has a read-only field control bound to an element of an array variable of the page at a constant index, through a binding that calls nothing, with ApplicationArea, Editable and a CaptionClass that calls nothing. The open, the landing, the refresh and the later steps run as on the page without it, and the control shows the element as the page's triggers set it. The page is flagged from its open on. A binding with a variable index, through a call, or with another property or trigger keeps the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 9655, its item on a field control bound to an array element (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1693 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedArrayElementControl.al, the cells :688-726, 3 tests: the repro of the item :688, the control without its CaptionClass :702, the element set in OnAfterGetRecord, shown as Resolved :716; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9655],
        files: &["tests/al-language/pages/currpage/ListNewLineExtraCodeCodedArrayElementControl.al"],
        since: "2026-11-29",
    },
}
