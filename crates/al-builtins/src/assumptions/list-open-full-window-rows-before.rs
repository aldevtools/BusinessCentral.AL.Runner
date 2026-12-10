ListOpenFullWindowRowsBefore => {
    id: "list-open-full-window-rows-before",
    assumed: "The open read of a list with OnFindRecord, OnNextRecord and OnAfterGetRecord but no OnAfterGetCurrRecord, whose first window of 20 rows is full, steps back with OnNextRecord(-1) and reads each row until it answers 0 (pinned with 9 rows above, for a page of its own and a ListPart: pages/list-order/AiListOrderTests.al:1090, :1127, corpus:\"LT PnF Find List Moves\"/SF_DayList_OpensOnDayTen_Next_Previous, corpus:\"LT PnF Find List Moves\"/SF_DayHost_RunWithFilter_OpensPart). A step back that reaches 20 rows above stops there and asks no more: pinned for a page of its own (corpus:\"LT AI List Paging Order\"/PageRun_RecordOnThirtiethOfSixty_Nav PageRun_RecordOnThirtiethOfSixty_Nav). Assumed: a ListPart stops there the same way.",
    tests: "ERM Base Calendar (BaseCalendarEntriesShowCorrespondingRecords): Base Calendar Entries Subform keeps its position on the Date table in a global that OnAfterGetRecord sets.",
    probe: "Corpus PR 1823 (merged, not pinned yet), corpus:\"LT PnF Find List Moves\" WD_DayHost_RunModal_PartOpensOnDayThirty_StepsBackTwentyRows: the ListPart of a ListPlus host opened by Page.RunModal, its rows on every day 1 to 60, opened on day 30, steps back over 20 rows and asks no more; measured on a local OnPrem w1 BC of the newest supported major and asserted.",
    awaiting: Awaiting {
        issues: &[5887, 9957],
        cases: &[r#"corpus-pr1823:"LT PnF Find List Moves"/WD_DayHost_RunModal_PartOpensOnDayThirty_StepsBackTwentyRows"#],
        since: "2026-12-02",
    },
}
