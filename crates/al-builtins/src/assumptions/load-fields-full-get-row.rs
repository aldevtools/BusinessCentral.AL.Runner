LoadFieldsFullGetRow => {
    id: "load-fields-full-get-row",
    assumed: "A Get under SetLoadFields of a database row that a full Get (no load fields) through another Record variable read earlier in the session (the same variable keeps what its buffer loaded, main), while the row keeps the SystemRowVersion it had at that full Get (no write since), returns the row fully loaded: AreFieldsLoaded answers true for every field, also after a later fetch of the same row that keeps the buffer, until Clear. Only AreFieldsLoaded reads it; every other reader keeps the partial load (a read of an omitted field gives the stored value either way). A row inserted but never read with a full Get, a FindFirst, and a row written since its full Get keep the partial load (main). SelectLatestVersion and a restore of the session's data forget the rows.",
    tests: "No Microsoft test. Corpus PR 1638 (merged, not pinned yet): tests/al-language/record/filters/ByValueOwnTableViewFacts.al:1022-1036 LoadFields_GetAfterEarlierFullGet, :758 Table_SetLoadFieldsBeforeRead, with the neighbors :991-1003 (inserted, not read) and :1040-1062 (FindFirst), green on the corpus CI.",
    probe: "Corpus PR 1638 (pinned by the next corpus bump). Not measured: a Get through a RecordRef, a Get after a Commit (both served as the Record variable's Get). A full read by Find or Next notes no row (main).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr1638:"BVF Load Fields Tests"/LoadFields_GetAfterEarlierFullGet"#,
            r#"corpus-pr1638:"BVF View Facts Tests"/Table_SetLoadFieldsBeforeRead"#,
        ],
        since: "2026-12-04",
    },
}
