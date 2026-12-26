CopyFiltersFilterGroup => {
    id: "copy-filters-filter-group",
    assumed: "`Target.CopyFilters(Source)` makes the source's current filter group the target's current one and gives the target the source's filters of every group at the same group numbers. The target's own filters go, except those of group 1 when the source has none there; the group the target stood in, a negative one too, does not matter. A record copied to itself keeps its filter group, its row and its fields, and has no filter left outside group 1. A test is flagged where the filter group moves, a filter of group 1 of the target stays after a copy from another record, a record copied to itself loses a filter, or the target stands in a negative group other than -1.",
    tests: "No Microsoft test. A standalone app on a local BC of the 28 series, minor 5: source groups -100, -6, -5, -4, -3, -2, -1, 0, 1, 2, 3 (empty), 4, 7 and 10, target groups -100, -6, -5, -4, -3, -2, -1, 0, 1, 2, 4 and 5, targets with filters of their own, temporary and stored records, the self copy before and after a row was read, and a global record read in the next test method. The self copy of a record that stands in group -100, -5 or -2 (cells \"SelfCopy_\" of codeunit \"LT CFG Negative Groups\"): a stored and a temporary record with filters in groups 0, 1 and 2, and a temporary record with filters in groups 0 and 2.",
    probe: "Corpus PR 2778.",
    awaiting: Awaiting {
        issues: &[11153, 11342],
        cases: &[r#"corpus-pr2778:"LT CFG Copy Filters Groups""#, r#"corpus-pr2778:"LT CFG Group Cells""#, r#"corpus-pr2778:"LT CFG Negative Groups""#],
        since: "2026-12-25",
    },
}
