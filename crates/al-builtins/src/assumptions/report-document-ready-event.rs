ReportDocumentReadyEvent => {
    id: "report-document-ready-event",
    assumed: "With a subscriber to ReportManagement.OnAfterDocumentReady the test can see, a Report.SaveAs to a stream without parameters or a record raises OnDocumentReady once for the document it produces, and never when it answers false: as Xml for a report that is not processing-only, whatever its layout; as Pdf, Word or Excel for a report whose default layout is RDLC; as Pdf, Word or Html for a Word layout; as Excel for an Excel layout. DocumentStream holds the output of the save (the content of a placeholder output stays refused). Success true replaces the output with what the subscriber wrote to TargetStream, also when that is nothing; a write without Success is dropped. Report.Run, RunModal and Execute of a report with an RDLC layout and UseRequestPage = false raise it once with a PDF placeholder. Not covered, and main's answer: any read of ObjectPayload; a save to a file; Run, RunModal or Execute of a report without a layout or with a Word layout, or with a request page; a save with parameters or a record (a rendering one is refused, now after the report ran); a subscriber to OnDocumentReady only.",
    tests: "No Microsoft test. Outside report: al-runner issue 12532 (the reporter measured the Xml saves on BC of the 27 and 29 series).",
    probe: "Corpus PR 3091 (open), reports/document-ready/TestReportDocumentReady.al, codeunit \"Test Report Document Ready\" (the SaveAs_*, Run_*, RunModal_*, Execute_* and Write_* tests); corpus PR 3083 (open, by the reporter), codeunit for the two static Xml saves, no layout and RDLC, with DocumentStream holding the saved bytes.",
    awaiting: Awaiting {
        issues: &[12532],
        cases: &[r#"corpus-pr3091:"Test Report Document Ready""#, r#"corpus-pr3083:"LT SRS Tests""#],
        since: "2026-12-30",
    },
}
