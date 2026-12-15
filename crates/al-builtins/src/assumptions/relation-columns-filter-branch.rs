RelationColumnsFilterBranch => {
    id: "relation-columns-filter-branch",
    assumed: "Field.RelationTableNo and RelationFieldNo are 0 for a TableRelation of one `if` branch without an else whose conditions include a filter(), as for every other conditional relation. The measured cells: one filter condition on an Option and on a Code field, a const and a filter condition, two filter conditions; the related table alone, with a named field, and with a named field and a where(); fields of an own table and of Base Application. Taken from the rule, not measured: a FlowFilter or FlowField with such a relation, a field of a table extension, a relation that a tableextension gives with modify() to a field without one.",
    tests: "None: no Microsoft test reads the two columns of such a field.",
    probe: "Open corpus PR 2287, tests/al-language/metadata/platform-tables/FieldRelationFieldNoMoreShapes.al at b301a312: codeunit 84339, the cells FieldTable_Conditional_FilterOneBranch and the others named below, alike on every supported major in its CI.",
    awaiting: Awaiting {
        issues: &[10396],
        cases: &[r#"corpus-pr2287:"MD RelMore Shape Tests"/FieldTable_Conditional_FilterOneBranch"#, r#"corpus-pr2287:"MD RelMore Shape Tests"/FieldTable_Conditional_FilterOneBranchNotBlank"#, r#"corpus-pr2287:"MD RelMore Shape Tests"/FieldTable_Conditional_FilterOneBranchNamed"#, r#"corpus-pr2287:"MD RelMore Shape Tests"/FieldTable_Conditional_FilterOneBranchNamedWhere"#, r#"corpus-pr2287:"MD RelMore Shape Tests"/FieldTable_Conditional_ConstFilterOneBranch"#, r#"corpus-pr2287:"MD RelMore Shape Tests"/FieldTable_Conditional_FilterFilterOneBranch"#, r#"corpus-pr2287:"MD RelMore Shape Tests"/FieldTable_Conditional_BaseApp_FilterNamed"#, r#"corpus-pr2287:"MD RelMore Shape Tests"/FieldTable_Conditional_BaseApp_FilterNamedWhere"#, r#"corpus-pr2287:"MD RelMore Shape Tests"/FieldTable_Conditional_BaseApp_FilterOntoPlatform"#],
        since: "2026-12-15",
    },
}
