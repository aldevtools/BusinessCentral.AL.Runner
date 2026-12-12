RowVersionCurrentKeyTimestamp => {
    id: "row-version-current-key-timestamp",
    assumed: "Record.CurrentKey of a record of a stored table whose current key is the key on the field SystemRowVersion alone (`Row.SetCurrentKey(SystemRowVersion)`) reads `timestamp`, not `SystemRowVersion` (al-vm recmeta.rs `RecordOp::CurrentKey`). A key of other fields, a key that holds SystemRowVersion with other fields, and RecordRef.CurrentKey keep main's answer.",
    tests: "al-runner issues 10125 and 8814 (NP Retail job queue shape: a record on the SystemRowVersion key handed to a codeunit run, and the caller's CurrentKey read after it).",
    probe: "record/filters/ByValueRecordViewOwnTrigger.al of corpus PR 2154 (open, at 6ca747f0), `JobShape_RowVersionKey_NoReadIsolation_Run` and `JobShape_RowVersionKey_ReadIsolation_Run` (`caller_key` = `timestamp`). Not measured, so main's answer stays: RecordRef.CurrentKey, a key of SystemRowVersion with other fields, the key in a record handed by value.",
    awaiting: Awaiting {
        issues: &[10125, 8814],
        cases: &[r#"corpus-pr2154:"BVN Job Shape Tests"/JobShape_RowVersionKey_NoReadIsolation_Run"#, r#"corpus-pr2154:"BVN Job Shape Tests"/JobShape_RowVersionKey_ReadIsolation_Run"#],
        since: "2026-12-11",
    },
}
