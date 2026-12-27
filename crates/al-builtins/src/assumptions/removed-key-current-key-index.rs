RemovedKeyCurrentKeyIndex => {
    id: "removed-key-current-key-index",
    assumed: "On a table with a key declared with `ObsoleteState = Removed` (by the table or a table extension, anywhere after the primary key): RecordRef.CurrentKeyIndex(i) with i below 1 or above KeyCount raises AL:IndexOutOfRange (\"Index was outside the bounds of the array.\"), with the smallest Integer AL:Overflow (\"Arithmetic operation resulted in an overflow.\"), and leaves the current key; while the hidden SystemId key is current, RecordRef.CurrentKeyIndex() reads that key's Key table No., which counts the Removed keys (KeyCount is still the index that selects it). Every key is selected by its KeyIndex position. On a table with no TableType, TableType Normal or TableType Temporary, RecordRef.CurrentKeyIndex() on a current declared key reads that position when the key declared right after it is not Removed (the SystemId key counts as such a key), and the key's Key table No. when a Removed key follows it or when no key follows it (the last declared key of a table without a SystemId key). A disabled key, and a field list that is no key, read -1. The same holds on stored and temporary records, after CurrentKeyIndex(i) and after Record.SetCurrentKey and RecordRef.GetTable. Not covered: the number read on a declared key of a table with another TableType, which stays the position. A table without a Removed key keeps DB:KeyNotFound.",
    tests: "No Microsoft test. A standalone app on a local BC of the 28 series, minor 5: a Removed key first after the primary key, in the middle, twice, last, declared by the table and by its own extension, on a temporary RecordRef and after SetCurrentKey(SystemId) and GetTable; the smallest Integer as the index; tables with `TableType = Temporary` for the errors. For the number read on a declared key: a Removed key first, in the middle, last, twice, declared by the table and by its own extension, next to disabled keys and keys with the same first field, stored, temporary and after GetTable. Declared by an extension of another app: the SystemId key's number and a disabled key's error on tables of a dependency app, and the array bounds error on the Microsoft table Territory.",
    probe: "Corpus PR 2486 (merged, not yet pinned): KeyRefActiveDisabledKeyNumbers.al. Corpus PR 2551 (merged, not yet pinned): RecordRefCurrentKeyIndexRemovedNeighbors.al, the number read on each key. The other table types (CRM, CDS, ExternalSQL, Exchange, MicrosoftGraph), on a RecordRef opened temporary: corpus PR 2781.",
    awaiting: Awaiting {
        issues: &[10802, 11191],
        cases: &[
            r#"corpus-pr2486:"LT KRN Removed Key Index""#,
            r#"corpus-pr2551:"LT RKN Key Numbers""#,
        ],
        since: "2026-12-23",
    },
}
