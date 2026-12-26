LookupVariableControl => {
    id: "lookup-variable-control",
    assumed: "TestField.Lookup on a control bound to a page variable, with its own TableRelation `Table` or `Table.Field` (a primary key field) and no OnLookup, opens the control's or the table's LookupPageId list. Every close but Cancel picks the row the handler stands on; the pick runs OnAfterLookup, then writes the variable with OnValidate. Served on a top-level Card, StandardDialog or Worksheet with no extension; every other host, control, relation and list is refused.",
    tests: "No Microsoft test: al-runner issue 12008.",
    probe: "Open corpus PR 2881, tests/al-language/pages/lookups/LookupRelationVariable.al.",
    awaiting: Awaiting {
        issues: &[12008],
        cases: &[r#"corpus-pr2881:"VLK Variable Lookup""#],
        since: "2026-12-26",
    },
}
