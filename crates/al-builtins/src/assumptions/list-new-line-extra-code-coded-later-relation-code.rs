ListNewLineExtraCodeCodedLaterRelationCode => {
    id: "list-new-line-extra-code-coded-later-relation-code",
    assumed: "A List page of the page-with-code shape with other code (list-new-line-extra-code-coded) whose control for the later SetValue has a TableRelation over a table field with an OnValidate of its own: the field shape of the later SetValue over a Text field outside the primary key whose OnValidate is its own, and exactly the measured TableRelation: a Text field of the related table's primary key, with a where part of two field conditions, each from a field of the related table's primary key to a field of the page table's primary key, and one const condition (or the conditions of list-new-line-extra-code-coded-later-relation-conditions). The later SetValue takes the typed value whatever the related table holds (no row, the line's row, an inactive row, another line's row, the line's row in another case, a row that starts with the typed value) and runs as into a control without a TableRelation; the table field's own OnValidate runs. The page is flagged from its open on. Any other relation (a filter condition, no where part, other conditions, a target outside the related key) and a Code field keep the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 9606 (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1681 (merged, not pinned yet), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLaterRelationCode.al, the cells :430-519, 6 tests: no related row :430 (the repro of 9606), an active row of the line :444, an inactive row of the line :460, an active row of another line :475, the line's row in another case :491, the line's row that starts with the typed value :507; each reads the field only the table field's OnValidate writes, and whether the choice row's line is the saved line; green on a local Business Central 29.1 container, 3 runs of 3, and in the corpus CI on each major it runs.",
    awaiting: Awaiting {
        issues: &[9606],
        files: &["tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLaterRelationCode.al"],
        since: "2026-11-29",
    },
}
