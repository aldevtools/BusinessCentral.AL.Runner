CopyFiltersFilterGroup => {
    id: "copy-filters-filter-group",
    assumed: "`Target.CopyFilters(Source)` makes the source's current filter group the target's current one and gives the target the source's filters of every group at the same group numbers. The target's own filters go, except those of group 1 when the source has none there. A record copied to itself keeps its filter group, its row and its fields, and has no filter left outside group 1. A test is flagged where the filter group moves, a filter of group 1 stays a record copied to itself loses a filter or the target stands in group -5.",
    tests: "No Microsoft test. A standalone app on a local BC of the 28 series, minor 5: source groups -5, -1, 0, 1, 2, 3 (empty), 4, 7 and 10, target groups -5, -1, 0, 1, 2, 4 and 5, targets with filters of their own, temporary and stored records, the self copy before and after a row was read, and a global record read in the next test method.",
    probe: "Corpus PR 2778.",
    awaiting: Awaiting {
        issues: &[11153, 11342],
        cases: &[r#"corpus-pr2778:"LT CFG Copy Filters Groups""#, r#"corpus-pr2778:"LT CFG Group Cells""#],
        since: "2026-12-25",
    },
}
