ListNewLineExtraCodeCodedJoinedVisible => {
    id: "list-new-line-extra-code-coded-joined-visible",
    assumed: "A List page of the page-with-code shape with other code (list-new-line-extra-code-coded, with the properties of list-new-line-extra-code-coded-page-properties) whose action's Visible is one of the two forms the cells measure, over fields of Rec with any constants: (Rec.<enum field> = <value>) and (Rec.<Integer field> <> <number>), or (Rec.<enum field> = <value>) or (Rec.<the same field> = <value>). No step touches the action: the open, the landing, the refresh and the later steps run as on the page without it, with the expression true or false on the new line. The page is flagged from its open on. Any other join (three or more comparisons, an or of an enum and an Integer comparison, an and of two enum comparisons, a variable or an array element as an operand, not, a nested join, another comparison), and such an expression on a field control, on Enabled or on Editable keep the earlier behavior.",
    tests: "No Microsoft test: al-runner issues 9731 and 9732 (the reporter's repros, 1 test each, green on real Business Central 29.1).",
    probe: "Corpus pull request 1720 (merged at cc583dc5, not pinned yet), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedActionVisibleJoined.al, the cells :553-605, 4 tests: an enum comparison and an Integer comparison joined with and, false on the new line (the repro of 9732) :553 and true :581; two enum comparisons of one field joined with or, false (the repro of 9731) :567 and true :595; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9731, 9732],
        cases: &[r#"corpus-pr1720:"LT NX4 Tests""#],
        since: "2026-11-30",
    },
}