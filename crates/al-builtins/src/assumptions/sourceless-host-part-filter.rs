SourcelessHostPartFilter => {
    id: "sourceless-host-part-filter",
    assumed: "After the part's own CurrPage.Update, the test's Filter.SetFilter on a part of a page without a source table shows the rows of the new filter, as on a part whose host has one (al-vm pages/sourceless_host_filter.rs). Only on a top-level Card the test opened with OpenEdit, its one part an unlinked ListPart over a temporary table, the Update asked from a host action, the test's filter one value finding one row or cleared leaving rows, neither page with a page trigger, a control trigger but the host's actions, an extension, a subscriber or a property but SourceTableTemporary. Every other shape is refused.",
    tests: "No Microsoft test. The repro of al-runner issue 11239, run by its reporter on the three supported majors, and the corpus probe below, green on each of them in its pull request's CI.",
    probe: "testpage/parts/NoSrcHostPartFilter.al (codeunit 67492 LT NSPF Test): filter, key and order on a ListPart over a temporary table on a Card without a source table, before and after a second host action refilled the part, after OpenEdit and OpenView.",
    awaiting: Awaiting {
        issues: &[11239],
        cases: &[r#"corpus-pr2587:"LT NSPF Test"/EditHost_FilterTwiceAroundSecondAction_PartShowsFilteredRow"#, r#"corpus-pr2587:"LT NSPF Test"/EditHost_KeyAfterSecondAction_PartSortsByComponent"#, r#"corpus-pr2587:"LT NSPF Test"/EditHost_DescendingAfterSecondAction_PartSortsDescending"#],
        since: "2026-12-23",
    },
}
