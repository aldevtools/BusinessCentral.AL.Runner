LookupListWhereRelation => {
    id: "lookup-list-where-relation",
    assumed: "TestField.Lookup over a TableRelation with one where() condition (field() of a Code field, const() of one value, filter(x | '') of one value and blank; the value fits the related Code field) on a blank control opens the related table's LookupPageId list, filtered on the related field in filter group 0, which OnOpenPage reads and TestPage.Filter.GetFilter answers; at least one row matches; OK writes the picked value, Cancel leaves the control blank. A control that is not editable or not enabled, and a page that is not editable, take the pick too (measured and served for a Card opened for editing with field()). The list has Editable = false and may declare DataCaptionFields, hidden columns, hidden systempart Links and Notes, a RunObject action, an OnAction action and the two OnAfterGet triggers, or an OnOpenPage. The list may set ShowCaption = false on its repeater and Image on an action or action group, nowhere else. Served only in the shapes of `where_lookup_filter` (al-vm pages/relation_lookup.rs).",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2625 (merged into the corpus master; the pinned corpus does not hold it yet), tests/al-language/pages/lookups/LookupRelationWhere.al, codeunit \"LKW Lookup Where Relation\": tests TempDialog_FieldByField_FirstRow_OK to VariableDialog_ControlByFilter_FirstRow_OK, ControlNotEditable_SecondRow_OK to ControlRelationNotEditable_SecondRow_OK, and LookupRelationWhereLists.al (all eight tests), passed on real BC in the corpus CI. ShowCaption and Image: corpus PR 2760 (merged, not yet in the pinned corpus), LookupRelationWhereListFacts.al, codeunit \"LKF Lookup List Facts\", passed on BC 27.5, 28.5 and 29.0 in its corpus CI.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2625:"LKW Lookup Where Relation""#, r#"corpus-pr2625:"LKR Lookup Lists""#, r#"corpus-pr2760:"LKF Lookup List Facts"/ListWithFurtherFacts_FirstRow_OK"#, r#"corpus-pr2760:"LKF Lookup List Facts"/ListWithoutTheFlowFieldColumn_FirstRow_OK"#],
        since: "2026-12-23",
    },
}
