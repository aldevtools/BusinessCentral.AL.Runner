NewLineFailedStepBlank => {
    id: "new-line-failed-step-blank",
    assumed: "When the OnValidate of a control bound to a page variable raises an error on the untouched new-row line of a page whose view has no rows, and no earlier call of the test on the page failed: the TestPage shows blank controls. Pages: a top-level Worksheet opened by the test with OpenEdit or OpenView, a top-level List opened with OpenEdit, OpenView or OpenNew, or a ListPart in a host opened with OpenEdit; any page code, a temporary source table too. After it: Value of a control bound to a field reads blank, AssertEquals compares with blank, AsInteger and AsDecimal give 0, SetValue raises TestRowNotFound and Editable reads No; Next, First, Last, Previous, GoToRecord and GoToKey answer No and read no rows; New raises DB:ClientInsertDenied; Expand does nothing; Filter.SetFilter with a filter text that leaves the view without rows runs OnNewRecord and OnAfterGetCurrRecord once and the page stays blank; a page code CurrPage.Update reads the view again, and on a List whose code is the probe's, opened with OpenEdit over a database table, CurrPage.Update(true) after page code moved Rec with Find('-') from the new-row line onto the first row of the view, with or without a CurrPage.SaveRecord() before it, modifies that row and reads the view from its first row. Every other reader and method keeps the path without the mark. Measured on a local Business Central of the three supported majors by the probe.",
    tests: "No Microsoft test: al-runner issue 8523.",
    probe: "Corpus pull request 1944 (open), tests/al-language/pages/failed-update/StaleUpdateNewLine.al:1855-2412 (Worksheet methods), :2413-2970 (List methods), :2971-3292 (facts), :3293-3642 (List Boom modes 0, 2, 3); StaleUpdateNewLineFacts.al:547-750 (bare page, temporary table, part, field-bound errors, rows in the view).",
    awaiting: Awaiting {
        issues: &[8523],
        cases: &[r#"corpus-pr1944:"LT FU NewLine Tests""#, r#"corpus-pr1944:"LT FUG Failed Step Tests""#],
        since: "2026-12-04",
    },
}
