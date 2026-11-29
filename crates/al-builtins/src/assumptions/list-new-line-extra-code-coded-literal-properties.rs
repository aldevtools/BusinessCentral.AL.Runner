ListNewLineExtraCodeCodedLiteralProperties => {
    id: "list-new-line-extra-code-coded-literal-properties",
    assumed: "A List page of the page-with-code shape with other code (list-new-line-extra-code-coded, with the properties of list-new-line-extra-code-coded-page-properties) whose field controls also carry Editable = true, Visible = false or Style = None, each as a literal. The open, the landing, the refresh and the later steps run as on the page without them; a control whose Visible is the literal false is not on the test page, so a read of it raises the field-not-found error. The page is flagged from its open on. Another literal or value form of these properties keeps the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 9655 (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1692 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLiteralProperties.al, the cells :826-878, 4 tests: both controls of the repro of the item of 9655 :826, Editable = true alone :840, Style = None alone :854, Visible = false alone on a control the test does not read :868; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9655],
        files: &["tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLiteralProperties.al"],
        since: "2026-11-29",
    },
}
