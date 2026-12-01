BgTaskWorkerGroupOneBesideOwnEntry => {
    id: "bg-task-worker-group-one-beside-own-entry",
    assumed: "A page background task's worker reads with a filter it set itself in filter group 1 while the test session's filter group 1 holds the entries its login left plus exactly one more table's filter, none of them on the table it reads: the read is not cached, and the worker reads the rows as they are (al-vm query_cache.rs `group_key`), where BgTaskQueryCache.al:3391 measures the first answer kept with the login's entries alone. A test session holding other entries, or an entry of the table read (BgTaskWorkerFilterGroup1.al:489, :556), keeps the earlier behavior.",
    tests: "No Microsoft test. Main's result on the neighbor test OwnEntryOnOtherTable_MainReads (tests/neighbors/pin-bump-pages-bg-group1-login), not measured on BC.",
    probe: "Corpus issue 1703 (open): the repeated read of BgTaskQueryCache.al:3391 after the test session set a filter group 1 filter of its own on another table, on the three supported majors.",
}
