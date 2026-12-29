ReportRequestPageSaveExtensions => {
    id: "report-request-page-save-extensions",
    assumed: "SaveAsXml, SaveAsPdf and SaveAsExcel in the handler of a request page run every report extension of the report that changes its run, in the order the extensions apply, whether the extension has a requestpage section or not: its columns, its data items and its triggers. A requestpage section adds only its own triggers and controls. Measured for SaveAsXml, with one extension and with two, of apps on a dependency path (object ids rising and falling) and of independent apps, in each combination of extensions with and without the section. SaveAsPdf and SaveAsExcel run the report the same way and are not measured on their own. A report whose extensions all have a request page section needs no assumption.",
    tests: "No Microsoft test. Al-runner issue 10582, review of the pull request that serves report extensions of other apps.",
    probe: "Corpus pull request 3054, codeunit \"RXI Tests\": S13_RunModalPageSaveAsXml has an extension without a requestpage section. The combinations were measured with standalone apps on a local BC (the 28 series, minor 5) and are to be added to that pull request.",
    awaiting: Awaiting {
        issues: &[10582],
        cases: &[r#"corpus-pr3054:"RXI Tests"/S13_RunModalPageSaveAsXml"#],
        since: "2026-12-29",
    },
}
