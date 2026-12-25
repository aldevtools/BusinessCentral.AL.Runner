HostActionPartTestFilter => {
    id: "host-action-part-test-filter",
    assumed: "A host action whose code replaces the filters of a part's Rec (Reset, SetRange, Copy) and asks no CurrPage.Update on the part leaves the test's filters on the part's Rec, and no other filter in group 0 (al-vm pages/client_part_filters.rs). Only on a Card the test opened with OpenEdit and did not switch (OpenView only with no source table on the host and a temporary part), a ListPart without SubPageLink, whose group 0 filters were exactly the test's when the action started. Every other shape keeps what the action leaves.",
    tests: "No Microsoft test. The corpus probe below, the same values on the three supported majors in its pull request's CI.",
    probe: "testpage/filters/TestFilterAfterRecReset.al (codeunit 69861 LT FSR Test): a test filter on a part before a host action that changes the part's Rec, on hosts with and without a source table, stored and temporary parts.",
    awaiting: Awaiting {
        issues: &[11805],
        cases: &[r#"corpus-pr2796:"LT FSR Test"/TPart_One_Reset_HostAction_ViewKept"#, r#"corpus-pr2796:"LT FSR Test"/Part_One_Reset_HostAction_ViewKept"#, r#"corpus-pr2796:"LT FSR Test"/SrcPart_One_SetRangeOther_HostAction_ViewKept"#, r#"corpus-pr2796:"LT FSR Test"/SrcTPart_One_Reset_HostAction_ViewKept"#, r#"corpus-pr2796:"LT FSR Test"/TPart_Range_SetRangeQty_HostAction_ViewKept"#, r#"corpus-pr2776:"LT NSPR Test"/ValueFilter_BuildQuiet_FilterStillApplies"#],
        since: "2026-12-25",
    },
}
