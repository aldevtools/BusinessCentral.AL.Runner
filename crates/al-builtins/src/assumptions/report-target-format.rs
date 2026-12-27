ReportTargetFormat => {
    id: "report-target-format",
    assumed: "CurrReport.TargetFormat() gives the format of the run that calls it: the SaveAs format under the static Report.SaveAs to a stream, Pdf under a report variable's SaveAs with Pdf to a stream, None under Run, RunModal and Execute without a request page. It answers in the report's own OnPreReport, data item OnAfterGetRecord, OnPreRendering and OnPostReport, and in a reportextension's OnPreReport, OnPreRendering and OnPostReport, also in a procedure of the same object called from one of them. Served without this id, from the merged corpus: the report's own OnPreReport, except under a variable's SaveAs. Refused: every other trigger, a variable's SaveAs with another format, Print, a save to a server file, a run with a request page and a report that does not run. Format(Html) under an RDLC layout never gets here: the save fails before the first trigger.",
    tests: "al-runner issue 8074: the reporter's table of the 27 series, minor 5, and the 29 series, minor 2, for OnPreReport, OnPreRendering and OnPostReport. Corpus PR 2970 (open), codeunit 74155 \"TF8 TargetFormat Tests\", measured on a local Business Central of the 27, 28 and 29 series: RDLC, Word and Excel layout reports and two report extensions, per start method. On the 27 series its Run, RunModal and Execute cases assert the triggers up to OnPreRendering only.",
    probe: "datatypes/report/data-type/TargetFormatRenderingTests.al of corpus PR 2970 (open). Still to measure: the other triggers (OnInitReport, OnPreDataItem, OnPostDataItem, a modify's, a reportextension's data items), a variable's SaveAs with another format than Pdf, Print, a save to a server file, a run with a request page.",
    awaiting: Awaiting {
        issues: &[8074],
        cases: &[r#"corpus-pr2970:"TF8 TargetFormat Tests""#],
        since: "2026-12-27",
    },
}
