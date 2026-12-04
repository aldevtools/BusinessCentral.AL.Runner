LoadFieldsFullGetRow => {
    id: "load-fields-full-get-row",
    assumed: "A Get by primary key into a Record variable that fetched nothing before, of a database row of the session company that a full Get (no load fields) through another Record variable read earlier in the same test, with no write of the row, no Commit and no rollback between the two Gets, under a SetLoadFields list of one or more of these field classes: a stored field the table object declares itself (the primary key field, a Normal field, a Blob, a Media, a MediaSet field); a Normal field (not Blob, Media or MediaSet) that a table extension declares, of the table's app or of another app; SystemId, SystemCreatedAt, SystemCreatedBy, SystemModifiedAt, SystemModifiedBy; returns the row fully loaded: AreFieldsLoaded of that variable answers true while its buffer is unchanged since the Get (no Init, no assignment, no read of a missing field) and every field it reads is of those classes. The mark is taken where AreFieldsLoaded gives that answer. The lists SystemId, (SystemCreatedAt, SystemModifiedAt) and (SystemCreatedBy, SystemModifiedBy) with a read of fields the table declares or of system fields are pinned (P81LoadFields.al:451-555). Every other shape keeps the partial load (main): a list or a read with a Blob, Media or MediaSet field of a table extension, a list of FlowFields and FlowFilters only (its request is empty, as after RecordRef.SetLoadFields(0)), another system field.",
    tests: "No Microsoft test. Corpus PR 1638 (merged, not pinned yet): tests/al-language/record/filters/ByValueOwnTableViewFacts.al:1022-1036 LoadFields_GetAfterEarlierFullGet (SetLoadFields(Amount), AreFieldsLoaded(Kind) and (Amount) Yes). Corpus PR 1951 (open): tests/al-language/record/load-fields/RowCacheLoadFieldsLists.al, every list above and on a Base Application table extended by the test app, every field class read loaded; measured on a local BC of each of the three supported majors on 2026-12-04, with the same readings on each.",
    probe: "Corpus PR 1638 and corpus PR 1951 (pinned by a later corpus bump). Measured and kept main for now: a list of FlowFields or FlowFilters only (all loaded on BC; the runner request cannot tell it from RecordRef.SetLoadFields(0)). Not measured: a Blob, Media or MediaSet field of a table extension.",
    awaiting: Awaiting {
        issues: &[10301],
        cases: &[
            r#"corpus-pr1638:"BVF Load Fields Tests"/LoadFields_GetAfterEarlierFullGet"#,
            r#"corpus-pr1951:"RCL Row Cache Tests""#,
        ],
        since: "2026-12-04",
    },
}
