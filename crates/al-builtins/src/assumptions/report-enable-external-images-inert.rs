ReportEnableExternalImagesInert => {
    id: "report-enable-external-images-inert",
    assumed: "The report property `EnableExternalImages` (also on a reportextension) changes nothing a run observes on Run, RunModal, Execute and SaveAs (Xml, Pdf, Word, Excel, Html) of a report with no layout, an RDLCLayout property, a rendering section or ProcessingOnly: same results, errors and triggers with it true and unset. An RDLC layout with an external image item and the bytes of a Pdf are not measured. Report Metadata shows the declared value.",
    tests: "No Microsoft test. Issue 10990 (the reporter's repro). Pinned for a report without layout by corpus:\"LT Y Report Props Tests\"/EnableExternalImages_SaveAsXml_SameAsWithout and corpus:\"LT RCF Tests\"/RCF_EnableExternalImages_SaveAsAndExecute; the other shapes by the cells below.",
    probe: "Cells EnableExternalImages_* of corpus:\"LT RLP Render Tests\" on the local corpus branch p1219-report-layout-props (4a6d29ad0), green on a local Business Central, every pinned major; no corpus pull request open yet.",
    awaiting: Awaiting {
        issues: &[10990],
        cases: &["no-open-probe:LtRlpRenderTestsEnableExternalImages"],
        since: "2026-12-20",
    },
}
