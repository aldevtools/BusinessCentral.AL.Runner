LoadFieldsSetTableList => {
    id: "load-fields-set-table-list",
    assumed: "RecordRef.SetTable(Rec) and SetTable(Rec, false), with the RecordRef and the Record both on database rows of the same table, give the Record the RecordRef's SetLoadFields list, no list (the full load) included: a later Get of the Record loads what that list names, and an empty list the RecordRef got from SetLoadFields(0) or from a list of FlowFields and FlowFilters only is one a Get after a full Get of the row through another variable reads fully loaded. The mark is taken by every read of a list SetTable handed on in place of the Record's own, also after AddLoadFields with fields or a Copy of the Record: a Get, Find or Next of the Record (the list decides what that fetch loads), the answer of the function forms SetLoadFields(fields), AddLoadFields(fields) and SetBaseLoadFields() (it depends on the list they replace), and every other check of whether the Record has a list. SetTable itself, a read of the buffer it copied and the statement forms take none, and the Record's own SetLoadFields, AddLoadFields(), SetBaseLoadFields, Reset or Clear end it. A temporary Record or RecordRef and SetTable(Rec, true) keep the Record's own list (main).",
    tests: "No Microsoft test. Corpus PR 1951 (open): tests/al-language/record/load-fields/RowCacheLoadFieldsLists.al SetTable_* :411-710 (the Record's list Net, Amount or none; the RecordRef's list untouched after GetTable, SetLoadFields(0) or SetLoadFields(2); a RecordRef opened on the table with no list or SetLoadFields(7); with and without an earlier full Get of the row), measured on a local BC of each of the three supported majors on 2026-12-04, with the same readings on each.",
    probe: "Corpus PR 1951 (pinned by a later corpus bump). Not measured: temporary records, SetTable(Rec, true), a RecordRef in a Variant set into a RecordRef.",
    awaiting: Awaiting {
        issues: &[10301],
        cases: &[r#"corpus-pr1951:"RCL Row Cache Tests""#],
        since: "2026-12-04",
    },
}
