ListNewLineExtraCodeCodedJoinedVisible => {
    id: "list-new-line-extra-code-coded-joined-visible",
    assumed: "A List page of the page-with-code shape with other code (list-new-line-extra-code-coded, with the properties of list-new-line-extra-code-coded-page-properties) whose action's Visible joins two comparisons with and or with or, each an = or <> comparison of a variable of the page, an element of an array variable at a constant index, or a field of Rec or of a record variable, with a constant (an enum value or a number). No step touches the action: the open, the landing, the refresh and the later steps run as on the page without it, whether the expression is true or false. The page is flagged from its open on. Three or more comparisons, not, a nested join, another comparison, and such an expression on a field control, on Enabled or on Editable keep the earlier behavior.",
    tests: "No Microsoft test: al-runner issues 9731 and 9732 (the reporter's repros, 1 test each, green on real Business Central 29.1).",
    probe: "Corpus pull request 1720 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedActionVisibleJoined.al, the cells :550-571, 2 tests: an enum comparison and an Integer comparison joined with and, the repro of 9732 :550, two enum comparisons joined with or, the repro of 9731 :561; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9731, 9732],
        files: &["tests/al-language/pages/currpage/ListNewLineExtraCodeCodedActionVisibleJoined.al"],
        since: "2026-11-30",
    },
}