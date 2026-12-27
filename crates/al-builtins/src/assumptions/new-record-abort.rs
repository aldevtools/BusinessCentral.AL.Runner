NewRecordAbort => {
    id: "new-record-abort",
    assumed: "A TestField error (code TestField) raised by the page's own OnNewRecord at the open's own landing of `blank-record-landing` ends the page: no OnQueryClosePage or OnClosePage runs. The test's OpenEdit (OpenView on a Worksheet) of a page without a Caption raises `Page <page name> has to close.` with the code FormAbort:TestField; Page.RunModal with a handler raises the TestField error with the code ClientPageAbort:FormAbort. TestPage.OpenNew of a page whose own OnNewRecord raises with the code Dialog or TestField, over a view that holds no row, on a stored source and without a Caption, raises `Page New - <page name> has to close.` with the code FormAbort:Dialog or FormAbort:TestField. Every fact by equality: the error code, that the page's own trigger raised it, the route, the cause (the open, not a filter or First), no Caption, the facts of `blank-record-landing` that the page and its record hold (no page part, Integer handed filters; OpenNew too). Every other route and cause keeps main's answer: BC ends the test uncatchably after a filter or First and at OpenNew over rows, so no cell asserts it.",
    tests: "No Microsoft test: al-runner issue 6924 (a TestPage opened over a filter that hides every row, whose OnNewRecord raises).",
    probe: "Corpus PR 2392 (aldevtools/BusinessCentral.AL.Language.Tests, merged), tests/al-language/pages/newrecord-blank-row/tests/TestBlankRow*.al (141 cells), and corpus PR 2401 (aldevtools/BusinessCentral.AL.Language.Tests, merged), tests/al-language/pages/newrecord-blank-row-shapes/TestBlankRowShapes*.al (147 cells, codeunits `BRY T <shape>`), equal on a local BC of each of the three supported majors: the BRY *_TestField_* cells and AeEdit_tf, AeView_tf, AeRunModal_tf, AeNew_* of PR 2392. Not measured, so main's answer stays: Page.Run, a page with a Caption, OpenNew over rows, a TestField after a filter or at First.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2392:"BRX T W_5""#, r#"corpus-pr2392:"BRX T C_5""#],
        since: "2026-12-19",
    },
}
