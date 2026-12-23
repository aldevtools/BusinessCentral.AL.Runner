FindsetForUpdateReadIsolation => {
    id: "findset-for-update-read-isolation",
    assumed: "FindSet(true) on a record or RecordRef of a database table sets what ReadIsolation answers to UpdLock: with or without the second argument, over any level assigned before, also when it finds no row. It stays through Next, later finds, Get, Init, a new filter or key, Copy, RecordRef.GetTable, SetTable and Duplicate. Reset, Clear, LockTable and an assigned level replace it; an assignment with `:=`, TransferFields and a by-value copy do not take it along. FindSet(false), a temporary record and a LockTable before a plain find leave the answer as it was.",
    tests: "al-runner issue 10532, the reporter's repro. A standalone app ran on a local Business Central of the 28 series (tests/neighbors/fix-10532-findset-isolation).",
    probe: "record/filters/ByValueHandOnView.al of corpus PR 2060 (merged, not in the pinned corpus): a FindSet(true) loop, its by-value copy and a temporary record. record/FindSetForUpdateReadIsolation.al of corpus PR 2621 (open): the other shapes. Not served: in Business Central FindSet(true) also starts a write transaction, the runner keeps its old answer (al-runner issue 11332). Still to measure: what a Variant holding the record answers.",
    awaiting: Awaiting {
        issues: &[10532, 11332],
        cases: &[r#"corpus-pr2621:"LT FSU Read Isolation Tests""#],
        since: "2026-12-23",
    },
}
