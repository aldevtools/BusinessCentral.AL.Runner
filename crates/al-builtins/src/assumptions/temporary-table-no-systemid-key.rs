TemporaryTableNoSystemidKey => {
    id: "temporary-table-no-systemid-key",
    assumed: "A table with `TableType = Temporary` has no hidden SystemId key: RecordRef.KeyCount is the number of its declared keys that are not Removed, RecordRef.KeyIndex(KeyCount + 1) raises the error of an index outside the keys, RecordRef.CurrentKeyIndex(KeyCount + 1) raises the error of an index that selects no key (DB:KeyNotFound without a Removed key, AL:IndexOutOfRange with one), RecordRef.CurrentKeyIndex() reads -1 after Record.SetCurrentKey(SystemId) and RecordRef.GetTable, and the Key virtual table has no `$systemId` row for the table. The last declared key of such a table reads its Key table No. A temporary record of a table of another TableType keeps the SystemId key.",
    tests: "No Microsoft test. A standalone app on a local BC of the 28 series, minor 5: tables with `TableType = Temporary` with no Removed key, a Removed key first and a Removed key last, opened with RecordRef.Open (temporary or not) and filled with GetTable; a normal table on a temporary RecordRef and a temporary Record variable as the control.",
    probe: "Corpus PR PROBE_PR_NUMBER (open): RecordRefCurrentKeyIndexRemovedNeighbors.al. Corpus PR 2486 (open) holds the Key table rows. Not measured: a table with a TableType other than Normal and Temporary, which RecordRef.Open refuses.",
    awaiting: Awaiting {
        issues: &[11191],
        cases: &[r#"corpus-prPROBE_PR_NUMBER:"LT RKN Key Numbers""#],
        since: "2026-12-23",
    },
}
