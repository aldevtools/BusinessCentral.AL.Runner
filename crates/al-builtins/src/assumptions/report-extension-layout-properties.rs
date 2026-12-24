ReportExtensionLayoutProperties => {
    id: "report-extension-layout-properties",
    assumed: "A reportextension with an RDLCLayout, WordLayout or ExcelLayout property no longer refuses the run of the report it extends  in these shapes, each with `UseRequestPage = false` and without `ProcessingOnly`: a base report without layout and one or two extensions with only `RDLCLayout`: the report has an RDLC layout, runs and saves, the extensions' triggers in order; a base report without layout and one extension with only `WordLayout`, or only `ExcelLayout`: the report still has no layout (every SaveAs except Xml gives no layout); a base report with only an `RDLCLayout` property and one extension with only `RDLCLayout`. Also not served: an extension of another app, a second extension without a layout property, an extension with a rendering section, two properties that name one file. Every other shape (an extension with two layout properties, a base report with Word or Excel layout, a request page that is not false, a base report with ProcessingOnly, DefaultLayout or a rendering section, two extensions of different kinds) keeps main's answer. Only where every extension with a layout property has a trigger of its own (every cell has one); an extension with nothing else keeps main's answer, its properties ignored. The SaveAs of Html (RDLC extension layouts) and of Excel and Html of a ProcessingOnly report stay refused, as on main.",
    tests: "No Microsoft test. Issue 10994 (the reporter's repro).",
    probe: "Cells ReportExtension_* of \"LT RLP Render Tests\", corpus pull request 2510 (merged, not in the pinned corpus yet).",
    awaiting: Awaiting {
        issues: &[10990, 10994],
        cases: &["no-open-probe:LtRlpRenderTestsExtension"],
        since: "2026-12-20",
    },
}
