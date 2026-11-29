ListNewLineExtraCodeCodedLandingFieldRelation => {
    id: "list-new-line-extra-code-coded-landing-field-relation",
    assumed: "A List page of the page-with-code shape with other code whose landing control has the TableRelation of list-new-line-extra-code-coded-landing-relation with one const condition, over a table field that declares the same TableRelation itself with ValidateTableRelation = false, and no table extension adding one. The value typed is not looked up in the related table: the line shows and saves it as typed, whether a related row holds it, holds it only filtered out, holds it in another case, holds a longer value that starts with it, or none does. The page is flagged from its open on. A table field relation other than the control's, and ValidateTableRelation left true, keep the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 9655, its item on the landing table field with its own TableRelation (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1711 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLandingFieldRelation.al, the cells :419-492, 5 tests: a related row A not blocked, the repro of the item :419, no related row :434, only a blocked row :448, a related row a in lower case :463, a related row AB that only starts with the typed A :478; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9655],
        files: &["tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLandingFieldRelation.al"],
        since: "2026-11-29",
    },
}
