SaveasInitAndPostReportError => {
    id: "saveas-init-and-post-report-error",
    assumed: "Two places where Error('literal'), or the MaximumDatasetSize cancel of a report the trigger runs (Run, or a SaveAs as a statement), leaves a Report.SaveAs without parameters and without a RecordRef. (1) OnInitReport of the static Report.SaveAs(Id, ..), to a stream or to a file, whatever the format and the layout: with its result used it answers false, the error is the last error and nothing is written; the statement form raises it, and so does a SaveAs on a report variable, also with its result used. The same for a report without a layout saved as Pdf, Word, Excel or Html, and for a processing-only report saved as Xml. (2) OnPostReport, of the report or of a reportextension: before the error is answered the stream gets the whole output, the same as after a save without an error, with or without a dataset row: as Xml, as Word, Pdf and Html of a report with a Word layout (with a reportextension only Word), and after the cancel as Pdf of a report with an RDLC layout. An error in an earlier trigger or in a column leaves the stream alone. Every other error, output and call keeps the answer it had.",
    tests: "No Microsoft test. Measured in standalone apps on the 28 series, minor 5: 136 cells of an error in OnInitReport (no layout, an RDLC and a Word layout, processing-only, every format, a stream and a file) and 150 of an error in OnPostReport to a stream. In 122 of the 150 the output was compared with a save without an error of the same report: 120 are the same, two (Xml, no layout) are not, cause unknown. The Pdf output of an RDLC layout was only seen to have content: the save without an error did not render there.",
    probe: "Corpus PR 2582, reports/maximum-dataset-size/MdoTests.al (codeunit \"LT MDO Tests\").",
    awaiting: Awaiting {
        issues: &[10589],
        cases: &[r#"corpus-pr2582:"LT MDO Tests""#],
        since: "2026-12-24",
    },
}
