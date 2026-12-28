FlowfieldLookupKeyIsolation => {
    id: "flowfield-lookup-key-isolation",
    assumed: "On a record that is not temporary, sorted by a key with one Lookup FlowField that the table itself declares (and otherwise stored fields), outside a page background task: ReadIsolation at any level, set at any point, and LockTable() without an argument change no row, no order and no value read. Only what ReadIsolation reads back changes, by the rules of any record: the level that was set, Default when none was set, after Reset and after LockTable, UpdLock after FindSet(true). This holds for a Date, Code, Integer, Text, Decimal or Boolean lookup. Under a Date lookup, Get and Find with =, > or < also run, the row read carries the looked up value and Next goes on from it. A temporary record, a DateTime lookup, two lookups in one key, a lookup that a table extension declares, a page background task, GetBySystemId of a Record, Find without an argument or with =>, and LockTable with arguments are not measured and keep the answer they had.",
    tests: "al-runner issue 7427.",
    probe: "Corpus PR 3013 (KeyLookupFlowFieldIsolation.al and KeyLookupFlowFieldIsolationCalls.al), measured on a local BC of the 28 series.",
    awaiting: Awaiting {
        issues: &[7427],
        cases: &[
            r#"corpus-pr3013:"RIF Read Tests""#,
            r#"corpus-pr3013:"RIF Call Order Tests""#,
        ],
        since: "2026-12-28",
    },
}
