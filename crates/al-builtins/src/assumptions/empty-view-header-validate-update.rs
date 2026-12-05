EmptyViewHeaderValidateUpdate => {
    id: "empty-view-header-validate-update",
    assumed: "A page of PageType List over a database table, opened for view, showing no row (its view was empty), no part and no host. The test's SetValue writes a control of the page itself (no page extension declares it or adds a trigger to it), bound to a page variable, and its OnValidate calls CurrPage.Update(false) (with or without CurrPage.SaveRecord() first) while the view has at least one row. Rec stands on no row of that view, Rec holds no marks and is not MarkedOnly, and the filters of Rec are all in filter group 0 or all in filter group 2. Of the row triggers OnAfterGetRecord, OnAfterGetCurrRecord, OnNewRecord, OnFindRecord and OnNextRecord, the page and its page extensions declare exactly OnAfterGetCurrRecord. The client reads the page as when it opens, from the first row of the view, which becomes current: OnAfterGetCurrRecord runs once on that row, and Next, Last and First then move as on any list. Every other page or state keeps the runner's refresh as before (a Lookup, OpenEdit and its new line, controls of page extensions, OnAfterGetRecord alone, Update(true) without OnAfterGetRecord, other filter groups).",
    tests: "No Microsoft test. al-runner issue 6924: the reporter's suite on page 7002 \"Sales Prices\" opened with OpenView (8 tests, all Passed on real Business Central).",
    probe: "Open corpus pull request 1962 (branch probe-empty-view-validate-update), tests/al-language/pages/list-order/AiListOrderTests.al, codeunit 78862, pages 76873-76876 in QvUpdateEmptyValidate.al: QV_View_G0_Curr_Four, QV_View_G0_Curr_Two, QV_View_G0_Curr_One, QV_View_G0_Curr_Save_Two, QV_View_G2_Curr_Two green in its CI on all three measured BC majors (head 8e24c81e1). Open corpus pull request 1972 (branch probe-10344-empty-view-cells), tests/al-language/pages/list-order/QvEmptyViewCells.al, codeunit 87342, page 87341: QV_View_G0_Curr_Many (25 rows) and QV_View_G0_Curr_Stored_Two (filters unchanged, rows inserted), measured as a standalone app on a local Business Central.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr1962:"LT AI List Paging Order"/QV_View_G0_Curr_Four"#,
            r#"corpus-pr1962:"LT AI List Paging Order"/QV_View_G0_Curr_Two"#,
            r#"corpus-pr1962:"LT AI List Paging Order"/QV_View_G0_Curr_One"#,
            r#"corpus-pr1962:"LT AI List Paging Order"/QV_View_G0_Curr_Save_Two"#,
            r#"corpus-pr1962:"LT AI List Paging Order"/QV_View_G2_Curr_Two"#,
            r#"corpus-pr1972:"LT QV Empty View Cells"/QV_View_G0_Curr_Many"#,
            r#"corpus-pr1972:"LT QV Empty View Cells"/QV_View_G0_Curr_Stored_Two"#,
        ],
        since: "2026-12-04",
    },
}
