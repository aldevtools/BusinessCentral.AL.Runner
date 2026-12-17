FilteredFindSetBatchAfterFailedInsert => {
    id: "filtered-findset-batch-after-failed-insert",
    assumed: "A forward FindSet with three group-zero equality ranges on a four-field primary key can supply an assigned row to a guarded duplicate Insert(false) and statement Modify(false) in the same transaction. The target keeps the last key field. Both database hooks preserve the fields and filters. They do no database reads, or both run the Base Application sequence of missing CDS and CRM setup Gets followed by an empty API webhook subscription check through the measured routines. Next keeps the loaded primary key until it advances. The source uses default loading, isolation and security. Only this table was written. Five ordered source and target slots match exactly. Each Next follows one save of its preceding slot in the same scan.",
    tests: "The neutral BatchCopy.al probe checks values and database hook counts when copying five rows created in the transaction, when copying a second batch, and when copying within the same first two key fields after a third group was written, including a second independent copy and a copy of newly seeded groups after both earlier saves. BC raises DB:RecordChanged for committed pairs before any write and after writes to unrelated rows only. Runner still refuses the unrelated-writes case. A separate Base Application fixture repeats all five copies with that app loaded.",
    probe: "FilteredFindSetCopiesRowsWrittenInThisTransaction, FilteredFindSetCopiesAnotherTargetBatchAfterFirstSave, FilteredFindSetCopiesWithinSameHeaderKindAfterThirdBatch, FilteredFindSetCopiesTwoHeaderPairsInOneTransaction, FilteredFindSetCopiesAfterTwoCompletedHeaderPairs, FilteredFindSetAfterWritesToOtherRowsRaises, and FilteredFindSetAfterCommitWithoutLaterWriteRaises in corpus PR 2106, tests/al-language/record/crud/TestFilteredFindSetDuplicateCopy.al. The five Base-prefixed cases in the same codeunit check the same histories with Base Application present.",
    awaiting: Awaiting {
        issues: &[10662],
        cases: &[r#"corpus-pr2106:"REC Filtered Batch Copy Tests""#],
        since: "2026-12-10",
    },
}
