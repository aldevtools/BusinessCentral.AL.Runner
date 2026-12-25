CopyFiltersFilterGroup => {
    id: "copy-filters-filter-group",
    assumed: "`Target.CopyFilters(Source)` removes every filter of the target, makes the source's current filter group the target's current one and gives the target the source's filters of every group at the same group numbers. A record copied to itself keeps its filter group and has no filter left.",
    tests: "No Microsoft test. A standalone app on a local BC of the 28 series, minor 5: source groups -1, 0, 2, 3 (empty), 4, 7 and 10, target groups 0, 2, 4, 5 and -1, targets with filters of their own, temporary and stored records, and the self copy.",
    probe: "Corpus PR NNNN.",
    awaiting: Awaiting {
        issues: &[11153, 11342],
        cases: &[r#"corpus-prNNNN:"LT CFG Copy Filters Groups""#],
        since: "2026-12-25",
    },
}
