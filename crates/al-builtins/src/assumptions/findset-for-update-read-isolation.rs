FindsetForUpdateReadIsolation => {
    id: "findset-for-update-read-isolation",
    assumed: "FindSet(true) on a record or RecordRef of a database table, a system or virtual table or another company included, sets what ReadIsolation answers to UpdLock: with or without the second argument, over any level assigned before, also when it finds no row or the read raises. It stays through Next, later finds, Get, Init, a new filter or key, Commit, Copy, RecordRef.GetTable, SetTable, Duplicate and RecordRef assignment. A RecordRef also keeps it passed by value or as var, returned, in an array, and as an event or interface argument. Reset, Clear, Close, LockTable and an assigned level replace it, on a Record and a RecordRef. A Variant keeps it, assigned or passed to a Variant parameter of a procedure or an event, and GetTable reads it from there; a record assignment with `:=`, TransferFields, a returned record and a by-value record or array parameter do not take it along, also when a Variant holding the RecordRef is what is passed. FindSet(false), a temporary record and a LockTable before a plain find leave the answer as it was. A read of the Company table that the runner refuses stays refused.",
    tests: "al-runner issue 10532, the reporter's repro. A standalone app ran on a local Business Central of the 28 series (tests/neighbors/fix-10532-findset-isolation).",
    probe: "record/filters/ByValueHandOnView.al of corpus PR 2060 (merged, not in the pinned corpus): a FindSet(true) loop, its by-value copy and a temporary record. record/FindSetForUpdateReadIsolation.al of corpus PR 2621 (open): the other shapes. Not served: in Business Central FindSet(true) also starts a write transaction, the runner keeps its old answer (al-runner issue 11332).",
    awaiting: Awaiting {
        issues: &[10532, 11332],
        cases: &[r#"corpus-pr2621:"LT FSU Read Isolation Tests""#],
        since: "2026-12-23",
    },
}
