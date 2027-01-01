RelationWhereConstIsOneLiteral => {
    id: "relation-where-const-is-one-literal",
    assumed: "In the Validate check of a TableRelation `where(F = const(X))`, X is one value of F and no filter text: a member of an Option or Enum field, a text literal of a Code or Text field. On an Option field `filter(\"member\")` with one quoted identifier names that member too. Served, and this entry marked, only where the filter reading of the same text answers something else; a blank X keeps main's answer (al-sema `relation::one_literal`, al-vm `relation_literal.rs`). A member name is compared without case and with its blanks. Measured on the 28 series. Not covered, main's answer: F of any other type, `filter('text')` (filter text), `filter(\"member\")` on an Enum field, a FlowField or FlowFilter F, Lookup (BC reads the same text as a filter there; it stays refused), Rename of the related record, the completion of a typed key on a TestPage, the caption of a filtered list, CalcFormula (which reads the literal already).",
    tests: "An outside report ran its app on the 27 and 29 series: Validate and a count FlowField take `const(\"(New) Item\")`, `const(\"New (Item)\")` and `const(\"(Item)\")` on an Option field as the member (al-runner issue 12901).",
    probe: "CORPUS-PROBE",
    awaiting: Awaiting {
        issues: &[12901],
        cases: &["CORPUS-CASES"],
        since: "2027-01-01",
    },
}
