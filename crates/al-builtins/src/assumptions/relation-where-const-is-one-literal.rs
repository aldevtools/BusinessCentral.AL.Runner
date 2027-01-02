RelationWhereConstIsOneLiteral => {
    id: "relation-where-const-is-one-literal",
    assumed: "In the Validate check of a TableRelation `where(F = const(X))`, and when a Rename of the related record picks the references to rewrite, X is one value of F and no filter text: a member of an Option or Enum field, a text literal of a Code or Text field. On an Option field `filter(\"member\")` with one quoted identifier names that member too. Rename reads every where() condition on a primary key field of type Code, Text, Option, Enum, Integer or Boolean against the related row as it was before the rename, a plain const() and a filter() too; a literal on another field is read only where the rename leaves it unchanged, and the other conditions keep the filter reading of the new row. A plain condition that does not compare on either row keeps the new row, and a key that does not convert to the referencing field keeps the answer of the filter reading of the new row where that reading takes the arm. Served, and this entry marked, only where the filter reading of the same text on the new row answers something else (Rename: and a row holds the old key); a blank X keeps main's answer (al-sema `relation::one_literal`, al-vm `relation_literal.rs`). A member name is compared without case and with its blanks. Measured on the 28 series. Not covered, main's answer: F of any other type, `filter('text')` (filter text), `filter(\"member\")` on an Enum field, a FlowField or FlowFilter F, Lookup (BC reads the same text as a filter there; it stays refused), a Rename whose key does not convert to the referencing field and that only this reading takes, the arms of an earlier relation text, the completion of a typed key on a TestPage, the TableRelation of a page control's variable, the caption of a filtered list, CalcFormula (which reads the literal already), a where() on a key field of any other type (Date and so on), and a field() link on a key field of the related table.",
    tests: "An outside report ran its app on the 27 and 29 series: Validate and a count FlowField take `const(\"(New) Item\")`, `const(\"New (Item)\")` and `const(\"(Item)\")` on an Option field as the member (al-runner issue 12901). A standalone app on the 28 series measured which fields follow a Rename.",
    probe: "Corpus PR 3242, datatypes/record/tablerelation/CfaConstRelation.al: which rows Validate accepts for each const and filter form on Option, Enum, Code and Text fields. Corpus PR 3255, CfrConstRelationRename.al in the same folder: which fields follow a Rename of the related row. Corpus PR 3283, CfkKeyRename.al in the same folder: which row a condition on a key field is read against.",
    awaiting: Awaiting {
        issues: &[12901, 12990],
        cases: &[
            r#"corpus-pr3242:"CFA Const Relation Tests""#,
            r#"corpus-pr3255:"CFR Const Rename Tests""#,
            r#"corpus-pr3283:"CFK Key Rename Tests""#,
        ],
        since: "2027-01-01",
    },
}
