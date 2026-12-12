RowVersionFilterTimestamp => {
    id: "row-version-filter-timestamp",
    assumed: "Record.GetFilters of a record of a stored table that holds exactly one filter, in filter group 0 on the field SystemRowVersion, names the field `timestamp`, not `SystemRowVersion` (al-vm views.rs `get_filters_caption`): `Row.SetCurrentKey(SystemRowVersion); Row.SetFilter(SystemRowVersion, '>%1&<=%2', 0, 9223372036854775807L)` then `Row.GetFilters()` reads `timestamp: >0&<=9223372036854775807`. RecordRef.GetFilters, a second filter, another filter group and every other field keep main's answer.",
    tests: "al-runner issues 10125 and 8814 (NP Retail job queue shape: a record on the SystemRowVersion key and filter handed to a codeunit run, whose callee reads the by-value copy); the probe observes the caller's GetFilters after the run.",
    probe: "record/filters/ByValueRecordViewOwnTrigger.al of corpus PR 2154 (open, at 6ca747f0), `JobShape_RowVersionKey_NoReadIsolation_Run` and `JobShape_RowVersionKey_ReadIsolation_Run` (`caller_f` = `timestamp: >0&<=9223372036854775807`). Not measured, so main's answer stays: RecordRef.GetFilters, a filter on another field next to it, a filter group other than 0, an equality or a list filter on SystemRowVersion.",
    awaiting: Awaiting {
        issues: &[10125, 8814],
        cases: &[r#"corpus-pr2154:"BVN Job Shape Tests"/JobShape_RowVersionKey_NoReadIsolation_Run"#, r#"corpus-pr2154:"BVN Job Shape Tests"/JobShape_RowVersionKey_ReadIsolation_Run"#],
        since: "2026-12-11",
    },
}
