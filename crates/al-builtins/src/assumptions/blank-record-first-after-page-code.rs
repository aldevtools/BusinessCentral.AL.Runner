BlankRecordFirstAfterPageCode => {
    id: "blank-record-first-after-page-code",
    assumed: "A page with a repeater shows its blank record over an empty view. The test then set a field of the page with SetValue or invoked an action with an OnAction, without an error, and the view held rows when that call ended. First() then answers Yes and the page shows the first row: the page's normal find runs, with OnFindRecord where the page has one. The last such call decides: one that leaves the view empty keeps the blank record, and First answers No also for rows the test inserts afterwards. The rows are counted in the table under the page's filters. Measured on a Worksheet, a List and a ListPlus, on a Worksheet with OnFindRecord and OnNextRecord that pass the call on to Rec, opened by OpenEdit and by Page.Run with a handler, with a field and an action of the page and of a page extension, for 1 to 60 rows. Not served here: the triggers BC runs right after the field or the action, and rows BC still shows after the test deleted them (al-runner issue 11200); the runner reads the rows at the First.",
    tests: "No Microsoft test asserts it. An outside report (al-runner issue 11168): page 344 Navigate, DocNoFilter.SetValue, Find.Invoke, First.",
    probe: "Corpus PR 2526 (aldevtools/BusinessCentral.AL.Language.Tests, open), tests/al-language/pages/blank-row-page-code/BlankRowPageCode.al, codeunit \"BLP Tests\". Measured with standalone apps on a local BC of the 28 series, minor 5 (issue 11168 matrix; cells V, A, X, Y, T, NT, CT, OT, ACT, VCT, TN, TO, TP, PT, ADT, VDT, E, ET, TC, TCT of the small-rule app).",
    awaiting: Awaiting {
        issues: &[11168, 11200],
        cases: &[r#"corpus-pr2526:"BLP Tests""#],
        since: "2026-12-23",
    },
}
