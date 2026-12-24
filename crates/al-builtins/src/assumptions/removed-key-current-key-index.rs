RemovedKeyCurrentKeyIndex => {
    id: "removed-key-current-key-index",
    assumed: "On a table with a key declared with `ObsoleteState = Removed` (by the table or a table extension, anywhere after the primary key): RecordRef.CurrentKeyIndex(i) with i below 1 or above KeyCount raises AL:IndexOutOfRange (\"Index was outside the bounds of the array.\"), with the smallest Integer AL:Overflow (\"Arithmetic operation resulted in an overflow.\"), and leaves the current key; while the hidden SystemId key is current, RecordRef.CurrentKeyIndex() reads that key's Key table No., which counts the Removed keys (KeyCount is still the index that selects it). Every other key is selected by its KeyIndex position. Not covered: the number read while a declared key is current (BC reads the Key table No. for some of them; the answer stays the position), and the SystemId key of a table with `TableType = Temporary`, which BC does not have (runner issue 11191; the answer stays the position). A table without a Removed key keeps DB:KeyNotFound.",
    tests: "No Microsoft test. A standalone app on a local BC of the 28 series, minor 5: a Removed key first after the primary key, in the middle, twice, last, declared by the table and by its own extension, on a temporary RecordRef and after SetCurrentKey(SystemId) and GetTable; the smallest Integer as the index; tables with `TableType = Temporary` for the errors. Declared by an extension of another app: the SystemId key's number and a disabled key's error on tables of a dependency app, and the array bounds error on the Microsoft table Territory.",
    probe: "Corpus PR 2486 (merged, not yet pinned): KeyRefActiveDisabledKeyNumbers.al. Not measured: a table with a TableType other than Normal and Temporary and a Removed key, which keeps the earlier answer.",
    awaiting: Awaiting {
        issues: &[10802],
        cases: &[r#"corpus-pr2486:"LT KRN Removed Key Index""#],
        since: "2026-12-23",
    },
}
