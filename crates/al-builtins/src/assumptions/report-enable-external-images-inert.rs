ReportEnableExternalImagesInert => {
    id: "report-enable-external-images-inert",
    assumed: "The report property `EnableExternalImages` changes nothing the runner observes on Run, RunModal, Execute and SaveAs (Xml, Pdf, Word, Excel, Html), on a report with: no layout, an RDLCLayout property, a WordLayout property, an ExcelLayout property, a rendering section (one RDLC layout, or a Word and an Excel layout), ProcessingOnly, or a shown request page. On an RDLC layout with an external image item BC runs and saves with the property true; without it BC fails with an internal rendering error, which the runner, not rendering layouts, does not raise. The bytes of a Pdf are not measured. The compiler refuses the property on a reportextension. Report Metadata shows the declared value.",
    tests: "No Microsoft test. Issue 10990 (the reporter's repro). Pinned for a report without layout by corpus:\"LT Y Report Props Tests\"/EnableExternalImages_SaveAsXml_SameAsWithout and corpus:\"LT RCF Tests\"/RCF_EnableExternalImages_SaveAsAndExecute; the other shapes by the cells below.",
    probe: "Cells EnableExternalImages_* of \"LT RLP Render Tests\" (corpus pull request 2510) for no layout, RDLCLayout, a rendering section and ProcessingOnly; WordLayout, ExcelLayout, the external image item, the Word and Excel rendering section and the request page were measured on a local Business Central and are in this work's corpus pull request.",
    awaiting: Awaiting {
        issues: &[10990],
        cases: &["no-open-probe:LtRlpRenderTestsEnableExternalImages"],
        since: "2026-12-20",
    },
}
