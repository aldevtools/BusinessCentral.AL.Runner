FilteredFindSetBatchAfterFailedInsert => {
    id: "filtered-findset-batch-after-failed-insert",
    assumed: "A forward FindSet with three group-zero equality ranges on a four-field primary key can supply an assigned row to a guarded duplicate Insert(false) and statement Modify(false) in the same transaction. The target keeps the last key field. Both database hooks preserve the fields and filters. They do no database reads, or both run the Base Application sequence of missing CDS and CRM setup Gets followed by an empty API webhook subscription check through the measured routines. Next keeps the loaded primary key until it advances. Five selected source rows and the exact related writes before the scan match the measured fixture. Further Next calls follow only an earlier save through this path.",
    tests: "The neutral BatchCopy.al probe checks values and database hook counts when copying five rows created in the transaction, when copying a second batch, and when copying within the same first two key fields after a third group was written, including a second independent copy and a copy of newly seeded groups after both earlier saves. It checks DB:RecordChanged for committed pairs before any write and after writes to unrelated rows only.",
    probe: "FilteredFindSetCopiesRowsWrittenInThisTransaction, FilteredFindSetCopiesAnotherTargetBatchAfterFirstSave, FilteredFindSetCopiesWithinSameHeaderKindAfterThirdBatch, FilteredFindSetCopiesTwoHeaderPairsInOneTransaction, FilteredFindSetCopiesAfterTwoCompletedHeaderPairs, FilteredFindSetAfterUnrelatedWritesRaises, and FilteredFindSetBeforeSameTableWriteRaises in corpus PR 2106, tests/al-language/record/crud/TestFilteredFindSetDuplicateCopy.al.",
    awaiting: Awaiting {
        issues: &[10662],
        cases: &[r#"corpus-pr2106:"REC Filtered Batch Copy Tests""#],
        since: "2026-12-10",
    },
}
