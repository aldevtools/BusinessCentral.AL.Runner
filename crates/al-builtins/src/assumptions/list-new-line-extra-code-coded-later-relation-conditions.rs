ListNewLineExtraCodeCodedLaterRelationConditions => {
    id: "list-new-line-extra-code-coded-later-relation-conditions",
    assumed: "A List page of the page-with-code shape with other code whose control for the later SetValue has the TableRelation of list-new-line-extra-code-coded-later-relation-code with more conditions: besides the two field conditions from the related table's primary key to the page table's primary key, at most one field condition from a field outside the related table's primary key to a field of the page table outside its primary key, of the same type, and one or three const conditions on fields of the related table. The later SetValue takes the typed value whatever the related table holds (no row, the line's row, a row the extra field condition or an extra const condition filters out) and runs as under list-new-line-extra-code-coded-later-relation-code. The page is flagged from its open on. A filter condition, two const conditions, two extra field conditions and an extra field condition between fields of other types keep the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 9733 (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1722 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLaterRelationSixConditions.al, the cells :714-789, 6 tests: three field and three const conditions with no choice row, the repro of 9733 :714, with the line's row :725, that row in another slot :737, that row blocked :749; three field and one const condition :761; two field and three const conditions :773; each reads whether the choice row's line is the saved line; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9733],
        files: &["tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLaterRelationSixConditions.al"],
        since: "2026-11-30",
    },
}