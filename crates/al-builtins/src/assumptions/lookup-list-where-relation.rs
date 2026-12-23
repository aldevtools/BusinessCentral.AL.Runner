LookupListWhereRelation => {
    id: "lookup-list-where-relation",
    assumed: "TestField.Lookup over a TableRelation with one where() condition (field() of a Code field, const() of one value, filter() of one value or the blank one) on a blank control opens the related table's LookupPageId list with that condition as a filter on the related field in filter group 0, which OnOpenPage reads and TestPage.Filter.GetFilter answers; OK writes the picked value, Cancel leaves the control blank. Served only in the shapes of `where_lookup_filter` (al-vm pages/relation_lookup.rs).",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2625 (open), tests/al-language/pages/lookups/LookupRelationWhere.al, codeunit \"LKW Lookup Where Relation\": 21 tests, :336-:658, passed on real BC in the corpus CI.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2625:"LKW Lookup Where Relation""#],
        since: "2026-12-23",
    },
}
