EmptyViewHeaderValidateUpdate => {
    id: "empty-view-header-validate-update",
    assumed: "A List page over a database table, opened by the test with OpenView, showing no row (its view was empty), no part and no host: the test's SetValue on a control of the page itself (no page extension declares it or adds a trigger to it), bound to a page variable, runs an OnValidate that changes Rec's filters so the view has rows and calls CurrPage.Update(false) (with or without CurrPage.SaveRecord() first). Rec stands on no row of the new view, Rec holds no marks and is not MarkedOnly, and the filters of Rec are all in filter group 0 or all in filter group 2. The page declares OnAfterGetCurrRecord and none of OnAfterGetRecord, OnNewRecord, OnFindRecord and OnNextRecord. Then the client reads the page as when it opens, from the first row of the new view, which becomes current: OnAfterGetCurrRecord runs once on that row, Next and First then move as on any list. Only for new views of 1 to 6 rows. Every other page or state keeps the runner's refresh as before (OpenEdit and its new line, controls of page extensions, OnAfterGetRecord alone, Update(true) without OnAfterGetRecord, other filter groups).",
    tests: "No Microsoft test. al-runner issue 6924: the reporter's suite on page 7002 \"Sales Prices\" opened with OpenView (8 tests, all Passed on real Business Central).",
    probe: "Open corpus pull request 1962 (branch probe-empty-view-validate-update), tests/al-language/pages/list-order/AiListOrderTests.al, codeunit 78862, pages 76873-76876 in QvUpdateEmptyValidate.al: QV_View_G0_Curr_Four, QV_View_G0_Curr_Two, QV_View_G0_Curr_One, QV_View_G0_Curr_Save_Two, QV_View_G2_Curr_Two green in its CI on all three measured BC majors (head 8e24c81e1).",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr1962:"LT AI List Paging Order"/QV_View_G0_Curr_Four"#,
            r#"corpus-pr1962:"LT AI List Paging Order"/QV_View_G0_Curr_Two"#,
            r#"corpus-pr1962:"LT AI List Paging Order"/QV_View_G0_Curr_One"#,
            r#"corpus-pr1962:"LT AI List Paging Order"/QV_View_G0_Curr_Save_Two"#,
            r#"corpus-pr1962:"LT AI List Paging Order"/QV_View_G2_Curr_Two"#,
        ],
        since: "2026-12-04",
    },
}
