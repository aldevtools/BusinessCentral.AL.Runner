NewRecordAbort => {
    id: "new-record-abort",
    assumed: "A TestField error (code TestField) raised by the page's own OnNewRecord trigger at the landing of `blank-record-landing` ends the page: no OnNewRecord follower, OnQueryClosePage or OnClosePage runs, and the open raises. The test's own OpenEdit (and OpenView on a Worksheet) of a page without a Caption raises `Page <page name> has to close.` with the code FormAbort:TestField; Page.RunModal with a handler raises the TestField error itself with the code ClientPageAbort:FormAbort. TestPage.OpenNew of a page whose own OnNewRecord raises any error with the code Dialog or TestField (Error(text), Error(''), TestField) raises `Page New - <page name> has to close.` with the code FormAbort:Dialog or FormAbort:TestField, for a page without a Caption. Every fact by equality: the error code, that the raise came from the page's own OnNewRecord trigger, the route, a page without a Caption property (for the text of the test's routes), a page without a part control. Every other route (Page.Run, a lookup, a page with a Caption) and every other error keeps main's answer or refuses.",
    tests: "No Microsoft test: al-runner issue 6924 (a TestPage opened over a filter that hides every row, whose OnNewRecord raises).",
    probe: "Corpus branch p1218-blank-row-r5 (aldevtools/BusinessCentral.AL.Language.Tests, commit b204cc024, corpus pull request 2392, open), tests/al-language/pages/newrecord-blank-row/r5, equal on the three supported majors: AeEdit_tf_s0, AeEdit_tf_asg_s0, AeView_tf_s0, AeRunModal_tf_s0, AeNew_err_s0, AeNew_tf_s0, AeNew_empty_s0 (pages C, D, L, W, X in the variants _0 and _5; OpenNew on a Worksheet raises NotSupportedPageViewMode, main's answer). Still to measure: Error(ErrorInfo) at OpenNew; Page.Run; a page with a Caption.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2392:"BRX T W_5""#, r#"corpus-pr2392:"BRX T C_5""#],
        since: "2026-12-19",
    },
}
