KeyTableRemovedKeyRow => {
    id: "key-table-removed-key-row",
    assumed: "The Key virtual table (2000000063) has one row for a key that the table itself declares with `ObsoleteState = Removed`, although KeyCount and KeyIndex leave the key out. The row has the key's field names in the Key column, Enabled = Yes, and its No. is its place among all the declared keys (Removed ones counted), so the keys declared after it and the SystemId key, last, have a No. one higher per Removed key before them. The other columns of the row (ObsoleteState, Clustered, Unique, MaintainSIFTIndex, SumIndexFields) are taken from the declaration as for any key; the probe does not read them. This holds for a table of the app under test, where a key before the Removed key is declared. A Removed key that a table extension declares has no row as before, and a Removed key declared first (before any other key) is refused when the table's rows are read.",
    tests: "No Microsoft test. Corpus PR 2224 (merged, not pinned yet; tests/al-language/recordref-fieldref/recordref/KeyRefActiveDisabledKeyMore.al, codeunit 73640, test KeyTable_OwnTables, CI run 49147478506, the three majors of the corpus CI agree): table 73622 declares Id, Gone (Removed), Off (disabled), Live; KeyIndex lists 4 keys, the Key table has 5 rows, one row without a KeyRef is Gone with Enabled = Yes, and exactly one key has a No. equal to its KeyIndex. The reporter of al-runner issue 10802 measured the same with a table of three keys (the repro reads the row by Key = 'Gone').",
    probe: "Corpus PR 2224 for the row, its Key and Enabled values, and the count of keys whose No. equals their KeyIndex. Derived, not read: the No. values themselves (1..5 in declaration order, SystemId last). Not measured: the ObsoleteState column and the other columns of the row, a Removed key of a table extension, a Removed key declared first, a Removed key on a field that is not Removed.",
    awaiting: Awaiting {
        issues: &[10802],
        cases: &[r#"corpus-pr2224:"LT KRA Disabled Key More"/KeyTable_OwnTables"#],
        since: "2026-12-14",
    },
}
