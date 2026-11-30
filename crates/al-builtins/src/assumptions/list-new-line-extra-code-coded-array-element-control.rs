ListNewLineExtraCodeCodedArrayElementControl => {
    id: "list-new-line-extra-code-coded-array-element-control",
    assumed: "A List page of the page-with-code shape with other code (list-new-line-extra-code-coded, with the properties of list-new-line-extra-code-coded-page-properties) that also has read-only field controls bound to exactly an element of an array of the page at a constant index, in a shape the cells measure: element 1 of an array of two Text elements, with or without a CaptionClass; element 1 of an array of two Text[30] elements; or elements 1 to 19 of an array of 30 Text[30] elements; with ApplicationArea, Editable = false, a CaptionClass that is the element at the same index of another array of the same type (required but for two Text elements), and a ToolTip or not. The open, the landing, the refresh and the later steps run as on the page without it, and the control shows the element as the page's triggers set it. The page is flagged from its open on. An editable control (no Editable = false), a binding with a variable index, through a call or with any other expression of the element (a comparison), another index, array size or element type (Extra[2] of two elements, an index outside the array, three elements, Text[250], Extra[20] of thirty), and another property (a Caption) or trigger keep the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 9655, its item on a field control bound to an array element (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1693 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedArrayElementControl.al, the cells :691-871, 7 tests: the repro of the item :691, the control without its CaptionClass :705, the element set in OnAfterGetRecord, shown as Resolved :719, the control with a ToolTip :775, both arrays of Text[30] :789, both :803, 19 controls on elements 1 to 19 of arrays of 30 Text[30] elements :859; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9655],
        cases: &[r#"corpus-pr1693:"LT NZ7 Tests""#],
        since: "2026-11-29",
    },
}
