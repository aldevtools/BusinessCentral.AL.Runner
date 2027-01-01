LookupVariableControl => {
    id: "lookup-variable-control",
    assumed: "TestField.Lookup on a control bound to a page variable, with its own TableRelation `Table` or `Table.Field` (a primary key field) and no OnLookup, opens the control's or the table's LookupPageId list. Every close but Cancel picks the row the handler stands on; the pick runs OnAfterLookup, then writes the variable with OnValidate. Served only in the shapes corpus PR 2881 measures: a top-level, saved, non-modal Card, StandardDialog or Worksheet without extensions, a Code variable, or a blank Text variable (on a Card, without a source table or with one opened to edit, or on a Worksheet), relating to a Code key field, a lookup list that filters nothing, or (over a held value that names a row) leaves in OnOpenPage, alike on both instances and without moving, SetRanges of one value on normal Boolean fields (each the measured step; several narrow one view) that show a row, and then opens on the held row where shown, else on the first shown row, or is a collapsed tree without triggers whose first row is a top row, which opens on its first row; a Text pick on a host with a source table takes a host on a row; every other host, control, value, relation, list and handler call is refused.",
    tests: "No Microsoft test: al-runner issue 12008.",
    probe: "Corpus PR 2881 (merged, not pinned), tests/al-language/pages/lookups/LookupRelationVariable.al and LookupRelationVariableShapes.al.",
    awaiting: Awaiting {
        issues: &[12008, 12291],
        cases: &[r#"corpus-pr2881:"VLK Variable Lookup""#, r#"corpus-pr2881:"VLS Lookup Shapes""#],
        since: "2026-12-26",
    },
}
