ListNewLineExtraCodeCodedLaterRelationCode => {
    id: "list-new-line-extra-code-coded-later-relation-code",
    assumed: "A List page of the page-with-code shape with other code (list-new-line-extra-code-coded) whose control for the later SetValue has a TableRelation over a table field with an OnValidate of its own: the field shape of the later SetValue over a Text field outside the primary key whose OnValidate is its own, and a TableRelation naming a Text field of one table with a where part of field conditions on fields of the page's table (at least one) and const conditions. The later SetValue takes the typed value whatever the related table holds (no row, the line's row, an inactive row, another line's row) and runs as into a control without a TableRelation; the page is flagged from its open on. A filter condition, a relation without a where part over such a field, and a Code field keep the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 9606 (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1681 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLaterRelationCode.al, the cells :421-476, 4 tests: no related row :421 (the repro of 9606), an active row of the line :435, an inactive row of the line :450, an active row of another line :465; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9606],
        files: &["tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLaterRelationCode.al"],
        since: "2026-11-29",
    },
}
