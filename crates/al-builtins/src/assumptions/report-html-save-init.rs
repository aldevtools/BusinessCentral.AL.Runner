ReportHtmlSaveInit => {
    id: "report-html-save-init",
    assumed: "The Html save of a report with one RDLC layout runs OnInitReport and then gives the unsupported-format error: the static Report.SaveAs without a parameters string, its answer used (false) or, to a stream without a RecordRef, as a statement (the error is raised). A report variable ran OnInitReport at its first use; with its answer used it gets false. Also served: a rendering section with an RDLC default and a Word layout, for a report without OnInitReport. An OnInitReport that raises an error or calls CurrReport.Quit: the used form still answers false with the format error, the statement form is refused. Refused: every other statement form, a report with a reportextension or request page code as a statement. Kept without this id: the used form's answer for a report without OnInitReport.",
    tests: "al-runner issue 8074: the reporter's table of the 27 series, minor 5, and the 29 series, minor 2 (OnInitReport runs before the failing Html save of an RDLC-only report). Corpus PR 2970 (open), codeunit 74155 \"TF8 TargetFormat Tests\", Rdlc_SaveAsHtml measures the raised error of the statement form; its report has no OnInitReport.",
    probe: "datatypes/report/data-type/TargetFormatRenderingTests.al of corpus PR 2970 (open). Still to measure: a corpus case that shows OnInitReport run before the failing Html save, an OnInitReport that raises an error or calls CurrReport.Quit, the variable and file statement forms, a parameters string, a reportextension, request page triggers.",
    awaiting: Awaiting {
        issues: &[8074],
        cases: &[r#"corpus-pr2970:"TF8 TargetFormat Tests""#],
        since: "2026-12-30",
    },
}
