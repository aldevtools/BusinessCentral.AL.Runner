HostActionPartTestFilter => {
    id: "host-action-part-test-filter",
    assumed: "A host action whose code replaces the filters of a part's Rec (measured with Reset, SetRange and Copy) and asks no CurrPage.Update on the part leaves the test's filters on the part's Rec, and no other filter in group 0 (al-vm pages/client_part_filters.rs). Only on a Card the test did not switch, opened with OpenEdit, or with OpenView without a source table over a temporary part; its one part an unlinked ListPart without OnFindRecord, OnNextRecord, OnAfterGetRecord or OnAfterGetCurrRecord (trigger or subscriber), sorted by its primary key ascending with no marks and no other filter group, whose group 0 filters were exactly the test's when the action started and showed a row. A part whose code calls SaveRecord or changes the sorting, or whose test filters change during the action, keeps what the action leaves. Every other shape keeps what the action leaves.",
    tests: "No Microsoft test. The corpus probe below, the same values on the three supported majors in its pull request's CI.",
    probe: "testpage/filters/TestFilterAfterRecReset.al (codeunit 69861 LT FSR Test): a test filter on a part before a host action that changes the part's Rec, on hosts with and without a source table, stored and temporary parts; OpenView: testpage/parts/NoSrcHostPartViewBlankLine.al (codeunit 67499 PAG VBL Tests).",
    awaiting: Awaiting {
        issues: &[11805],
        cases: &[r#"corpus-pr2776:"PAG VBL Tests"/ValueFilter_BuildQuiet_FilterStillApplies"#, r#"corpus-pr2796:"LT FSR Test"/TPart_One_Reset_HostAction_ViewKept"#, r#"corpus-pr2796:"LT FSR Test"/Part_One_Reset_HostAction_ViewKept"#, r#"corpus-pr2796:"LT FSR Test"/SrcPart_One_SetRangeOther_HostAction_ViewKept"#, r#"corpus-pr2796:"LT FSR Test"/SrcTPart_One_Reset_HostAction_ViewKept"#, r#"corpus-pr2796:"LT FSR Test"/TPart_Range_SetRangeQty_HostAction_ViewKept"#],
        since: "2026-12-25",
    },
}
