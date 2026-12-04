LoadFieldsFullGetRow => {
    id: "load-fields-full-get-row",
    assumed: "A Get by primary key, under a SetLoadFields list of one field of the table's own (an id below 2000000000), into a Record variable that fetched nothing before, of a database row of the session company that a full Get (no load fields) through another Record variable read earlier in the same test, with no write of the row, no Commit and no rollback between the two Gets, returns the row fully loaded: AreFieldsLoaded of that variable answers true for every field while its buffer is unchanged since the Get (no Init, no assignment, no read of a missing field). The mark is taken where AreFieldsLoaded gives that answer. The lists SystemId, (SystemCreatedAt, SystemModifiedAt) and (SystemCreatedBy, SystemModifiedBy) are pinned (P81LoadFields.al:451-555); every other list and every other shape keeps the partial load (main).",
    tests: "No Microsoft test. Corpus PR 1638 (merged, not pinned yet): tests/al-language/record/filters/ByValueOwnTableViewFacts.al:1022-1036 LoadFields_GetAfterEarlierFullGet (SetLoadFields(Amount), AreFieldsLoaded(Kind) and (Amount) Yes), with the neighbors :991-1003 (inserted, not read) and :1040-1062 (FindFirst), green on the corpus CI.",
    probe: "Corpus PR 1638 (pinned by the next corpus bump). Not measured: a list of several fields of the table's own, a list that mixes one with system fields, another list of system fields (all keep the partial load; al-runner issue 10301).",
    awaiting: Awaiting {
        issues: &[10301],
        cases: &[r#"corpus-pr1638:"BVF Load Fields Tests"/LoadFields_GetAfterEarlierFullGet"#],
        since: "2026-12-04",
    },
}
