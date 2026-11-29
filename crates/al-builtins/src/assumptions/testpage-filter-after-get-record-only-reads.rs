TestpageFilterAfterGetRecordOnlyReads => {
    id: "testpage-filter-after-get-record-only-reads",
    assumed: "A TestPage Filter.SetFilter on a top-level List page (PageType = List) whose row triggers are OnAfterGetRecord alone (no OnAfterGetCurrRecord, OnFindRecord or OnNextRecord), opened by the test with OpenEdit or OpenView, that leaves the page on a row: the page reads the window of the new view from its first row, then that row once more, as on a List with OnAfterGetCurrRecord (pages/triggers/PnF04ListOpenReads.al:165 ListOpen_FilteredView), and stands on the first row of the view; the moves and reads after it run as main's (al-vm pages/filter.rs `filter_landing_after_get_record_only`). Main's answer, kept until the probe measures it. Refused instead: the page opened with OpenEdit and the test's next call on it is Last, where Business Central reads `B;C;` over the filter and the Last and main read `B;C;B;` (pages/currpage/ListValidateFilterRefresh.al:934 List_ResetAfterTestFilterUpdateFalse `open`, page 97584).",
    tests: "No Microsoft test. The al-vm test pages_ui action_enabled_after_go_to_key::open_view_keeps_the_current_value (corpus testpage/ActionEnabledAfterGoToKey.al, the List of al-runner issue 7916 with OpenView, Filter.SetFilter and GoToKey) passes on main through this path.",
    probe: "Probe queued (al-runner issue 8717): the cells of ListValidateFilterRefresh.al's page without OnAfterGetCurrRecord after Filter.SetFilter on one or no row left, then Last, First, Next or a read; OpenEdit and OpenView, a non-key field, more rows than the window, a Worksheet, and the twin page with OnAfterGetCurrRecord as the control; the log after each step and the row shown.",
    awaiting: Awaiting {
        issues: &[8717],
        files: &["tests/al-language/pages/currpage/ListFilterAfterGetRecordReads.al"],
        since: "2026-11-29",
    },
}
