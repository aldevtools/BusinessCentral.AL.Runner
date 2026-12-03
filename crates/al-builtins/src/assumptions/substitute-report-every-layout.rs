SubstituteReportEveryLayout => {
    id: "substitute-report-every-layout",
    assumed: "A static Report.SaveAs to a stream without request parameters and without a record, as Xml, Pdf, Word, Excel or Html, of a report with no layout, an RDLC, a Word or an Excel layout (not processing-only), raises SubstituteReport (RunMode SaveAs, NewReportId -1 on entry) before the run. A report a subscriber sets runs as if called directly with the same call, when its own shape of that call raises SubstituteReport (a pinned one or one of these): its OnInitReport (not the source's), its layout errors, and for Xml OnDocumentReady with its id and its dataset. An Xml SaveAs on a report variable of a report with no layout, without parameters and record, raises OnDocumentReady after the dataset. Report.Print(Id, '') of a processing-only report that declares UseSystemPrinter raises SubstituteReport (RunMode Print) and a processing-only report with UseSystemPrinter a subscriber sets runs instead. The run marks this entry only when a subscriber set another report, or when a subscriber other than Base Application's ReportManagement (or one to ReportManagement's OnAfterSubstituteReport or OnAfterDocumentReady) listens. Not assumed, and kept as before: request parameters or a record with any layout but RDLC (and processing-only for Xml), a file target, a Custom or unknown layout, rendering formats of a processing-only report; a report a subscriber sets for any other shape is refused.",
    tests: "No Microsoft test. Outside report al-runner issue 10221 (its repro: Report.SaveAs of a report with no layout, Base Application's OnAfterSubstituteReport sets another report). Local probe on BC 27.5, 28.5 and 29.0, the same on all three: Xml_NoLayout, Xml_AcrossLayouts, Xml_Variable, Render_NoLayout, Render_WordSource, Print_ProcOnly.",
    probe: "corpus probe PR pending: tests/al-language/reports/SrsSaveAsSubstitute.al (codeunit 99597 \"LT SRS Tests\"), and the Matrix_* cells (without a swap, every format and layout kind, with parameters).",
    awaiting: Awaiting {
        issues: &[10221],
        cases: &[r#"corpus-pr0:"LT SRS Tests""#],
        since: "2026-12-03",
    },
}
