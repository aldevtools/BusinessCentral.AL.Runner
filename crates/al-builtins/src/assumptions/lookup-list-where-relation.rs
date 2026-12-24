LookupListWhereRelation => {
    id: "lookup-list-where-relation",
    assumed: "TestField.Lookup over a TableRelation with one where() condition (field() of a Code field, const() of one value, filter(x | '') of one value and blank; the value fits the related Code field) on a blank, editable and enabled control opens the related table's LookupPageId list, filtered on the related field in filter group 0, which OnOpenPage reads and TestPage.Filter.GetFilter answers; at least one row matches; OK writes the picked value, Cancel leaves the control blank. Served only in the shapes of `where_lookup_filter` (al-vm pages/relation_lookup.rs).",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2625 (open), tests/al-language/pages/lookups/LookupRelationWhere.al, codeunit \"LKW Lookup Where Relation\": tests TempDialog_FieldByField_FirstRow_OK to VariableDialog_ControlByFilter_FirstRow_OK, passed on real BC in the corpus CI; the cells appended after them are not yet relied on.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2625:"LKW Lookup Where Relation""#],
        since: "2026-12-23",
    },
}
