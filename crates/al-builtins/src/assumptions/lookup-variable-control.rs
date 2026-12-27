LookupVariableControl => {
    id: "lookup-variable-control",
    assumed: "TestField.Lookup on a control bound to a page variable, with its own TableRelation `Table` or `Table.Field` (a primary key field) and no OnLookup, opens the control's or the table's LookupPageId list. Every close but Cancel picks the row the handler stands on; the pick runs OnAfterLookup, then writes the variable with OnValidate. Served only in the shapes corpus PR 2881 measures: a top-level, saved, non-modal Card, StandardDialog or Worksheet without extensions, a Code variable, or a blank Text variable on a Card without a source table, relating to a Code key field, a lookup list that filters nothing as it opens and is no tree; every other host, control, value, relation, list and handler call is refused.",
    tests: "No Microsoft test: al-runner issue 12008.",
    probe: "Open corpus PR 2881, tests/al-language/pages/lookups/LookupRelationVariable.al.",
    awaiting: Awaiting {
        issues: &[12008],
        cases: &[r#"corpus-pr2881:"VLK Variable Lookup""#, r#"corpus-pr2881:"VLS Lookup Shapes""#],
        since: "2026-12-26",
    },
}
