SaveasInitAndPostReportError => {
    id: "saveas-init-and-post-report-error",
    assumed: "Two places where an error leaves a Report.SaveAs to a stream. (1) OnInitReport of the static Report.SaveAs(Id, ..): with its result used it answers false, the error is the last error and the stream holds nothing; the statement form raises it, and so does a SaveAs on a report variable, also with its result used. (2) OnPostReport, of the report or of a reportextension that adds a column: before the error is answered the stream gets the whole output, the same as after a save without an error; an error in an earlier trigger or in a column leaves the stream alone. For Error('literal') and for the MaximumDatasetSize cancel of a report the trigger runs (Run, or a SaveAs as a statement). Only without parameters and without a RecordRef, as Xml, as Word of a report with a Word layout, and after the cancel as Pdf of a report with an RDLC layout, the last two without a reportextension; the output with at least one dataset row. After the MaximumDatasetSize cancel in any other shape a look at the stream is refused; every other error keeps the answer it had.",
    tests: "No Microsoft test. Measured in a standalone app on the 28 series, minor 5: 58 cells of an error in OnInitReport and 130 of an error in OnPostReport, over no layout, an RDLC and a Word layout. In 102 of the 130 the output was compared with a save without an error of the same report: 100 are the same, two (Xml, no layout) are not, cause unknown. The Pdf output was only seen to have content: the save without an error did not render there.",
    probe: "Corpus PR 2582, reports/maximum-dataset-size/MdsTests.al (codeunit \"LT MDS Tests\").",
    awaiting: Awaiting {
        issues: &[10589],
        cases: &[r#"corpus-pr2582:"LT MDS Tests""#],
        since: "2026-12-24",
    },
}
