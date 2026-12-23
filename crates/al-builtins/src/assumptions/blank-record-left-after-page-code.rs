BlankRecordLeftAfterPageCode => {
    id: "blank-record-left-after-page-code",
    assumed: "A top-level Worksheet with a repeater, opened for edit, that shows its blank record over an empty view, after page code gave the view one to four rows and left Rec on the first of them: the OnValidate of a page variable field the test set, or the OnAction of an action the test invoked. First() then answers Yes and the page shows the first row. After the validated field (a page inside the gate of `blank-record-landing`), the client reads Rec's row and runs OnAfterGetCurrRecord, then reads every row of the view (the first once, a later one twice), each with OnAfterGetCurrRecord, and stands on the first row. After the action, the rows are read at the First. Not measured, main's answer stays: five rows or more, Rec on a later row or on no row, another page type, a part, a page opened for view. A view the page code left empty, and rows the test inserted itself, keep the blank record (First answers No).",
    tests: "No Microsoft test asserts it. An outside report (al-runner issue 11168): page 344 Navigate, DocNoFilter.SetValue, Find.Invoke, First.",
    probe: "Corpus PR 2526 (aldevtools/BusinessCentral.AL.Language.Tests, open), tests/al-language/pages/blank-row-page-code/BlankRowPageCode.al, codeunit \"BLP Tests\": WsTemp_/WsDb_Validate_1Rows/_3Rows/_4Rows_First, WsTemp_/WsDb_FindAction_1Rows/_3Rows/_4Rows_First, WsDb_TestInserts_3Rows_First (the contrast). Measured on a local BC of the 28 series, minor 5, with a standalone app (issue 11168 matrix).",
    awaiting: Awaiting {
        issues: &[11168],
        cases: &[r#"corpus-pr2526:"BLP Tests""#],
        since: "2026-12-23",
    },
}
