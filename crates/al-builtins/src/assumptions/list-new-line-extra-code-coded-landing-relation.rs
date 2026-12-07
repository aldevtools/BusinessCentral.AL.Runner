ListNewLineExtraCodeCodedLandingRelation => {
    id: "list-new-line-extra-code-coded-landing-relation",
    assumed: "A List page of the page-with-code shape with other code (list-new-line-extra-code-coded) whose landing control, the control whose first SetValue's table field inserts the new line, also declares a TableRelation: a field control of Rec with an OnValidate of its own over a Text field outside the primary key, without an extension trigger of the table field, and without a TableRelation of it or with the one of list-new-line-extra-code-coded-landing-field-relation, whose OnValidate inserts the line; the TableRelation names a Text field outside the primary key of one table, with no where part or with one const condition. The value typed is not looked up in the related table: the line shows and saves it as typed, whether a related row holds it, holds it only filtered out, holds it in another case, holds a longer value that starts with it, or none does. On such a page only that control lands; the page is flagged from its open on. A Code field is taken only on the sorted page beside the literal pair of list-new-line-extra-code-coded-literal-properties, the four pages the cells of that entry change, where the cells measure the landing control over a Code[30] field. A filter condition, two conditions, a related key field, a Code field on any other page, and a landing through another control keep the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 9604 (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1680 (merged, not pinned yet), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLandingRelation.al, the cells :559-644, 6 tests: a related row A not blocked :559 (the repro of 9604), no related row :574, only a blocked row :588, a related row a in lower case :603, a relation without a where part :618, a related row AB that only starts with the typed A :633; green on a local Business Central 29.1 container, 3 runs of 3, and in the corpus CI on each major it runs. A Code[30] landing field beside the literal pair on the sorted landing pages: corpus pull request 1965 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewLiteralRelationWideShapes.al, LT UL0 Tests :22561, 6 tests, and corpus pull request 1967 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewLiteralRelationLandingShapes.al, LT WL0 Tests :19308, 6 tests; green on a local Business Central 29.1 container, 3 runs of 3. Corpus pull request 1923 (merged at 8a836467, not pinned yet) makes a Code[30] only of fields without a TableRelation.",
    awaiting: Awaiting {
        issues: &[9604],
        cases: &[
            r#"corpus-pr1680:"LT NZ3 Tests""#,
            r#"corpus-pr1965:"LT UL0 Tests""#,
            r#"corpus-pr1967:"LT WL0 Tests""#,
        ],
        since: "2026-11-29",
    },
}
