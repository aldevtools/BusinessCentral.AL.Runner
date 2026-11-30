ListNewLineExtraCodeCodedLaterRelationConditions => {
    id: "list-new-line-extra-code-coded-later-relation-conditions",
    assumed: "A List page of the page-with-code shape with other code whose control for the later SetValue has a TableRelation over a table field with an OnValidate of its own, as in list-new-line-extra-code-coded-later-relation-code (the same field shape, and the target a Text field of the related table's primary key), but with another count of conditions, one the cells measure (field/const): none, 1/1, 2/0, 2/2, 2/3, 3/1, 3/3 or 4/3, each field condition from a field of the related table to a field of the page table of the same type, inside or outside either primary key, and each const condition on a field of the related table. The later SetValue takes the typed value whatever the related table holds (no row, the line's row, a row an extra field or const condition filters out) and runs as under list-new-line-extra-code-coded-later-relation-code. The page is flagged from its open on. Any other count (1/0, 0/1, more than four field or three const conditions), a filter condition, and a field condition between fields of different types keep the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 9733 (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1722 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLaterRelationSixConditions.al, the cells :1428-1601, 11 tests (field/const conditions): 3/3 with no choice row, the repro of 9733 :1428, with the line's row :1443, that row in another slot :1459, that row blocked :1475; 3/1 :1491; 2/3 :1507; no where part :1523; 1/1 :1539; 2/0 :1555; 2/2 :1571; 4/3 :1587; each reads whether the choice row's line is the saved line; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9733],
        cases: &[r#"corpus-pr1722:"LT NX5 Tests""#],
        since: "2026-11-30",
    },
}