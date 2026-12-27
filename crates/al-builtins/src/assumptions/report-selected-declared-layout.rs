ReportSelectedDeclaredLayout => {
    id: "report-selected-declared-layout",
    assumed: "Report.SaveAs by report number with a RecordRef to an OutStream, as a statement or with the answer used, of a report with an RDLC default layout, while Base Application's codeunit \"Design-time Report Selection\" holds a layout name: the report declares rendering layouts and no layout property, no Tenant Report Layout row has the name in any case, no Tenant Report Layout Selection row names the report, no report extension changes the run, and no subscriber but ReportManagement's listens to SelectReportLayoutCode. The name of an RDLC layout of the report, in the same letter case, with that app's id or none: Pdf, Word and Excel write the placeholder of the report's default layout when the run wrote a dataset row, so a layout BC cannot render still passes. No layout for the name (an app id of no app of the run, or an unknown name or other letter case with the report's app id or none, the last only for a report no report extension extends), for a report with no OnInitReport, OnPreReport, OnPostReport, data item trigger or request page trigger, and whose columns are each a table field: Pdf, Word, Excel and Html fail with ReportNoLayout and nothing of the report runs. Html of a named RDLC layout fails with ReportUnsupportedFormat. ReportManagement's own subscriber clears the selection, so these saves use it up and a save as Xml keeps it; BC raises no SelectedBuiltinLayoutType.",
    tests: "al-runner issue 12252: the reporter's two tests save a report as Pdf after SetSelectedLayout with a layout name and the app id, one of them with a default layout BC cannot render.",
    probe: "Corpus pull request 2975 (open, draft): reports/layouts-saveas/ReportSelectedLayoutTests.Codeunit.al, codeunits 79503 to 79507, measured by a standalone app on the 27 series, the 28 series and the 29 series with the same values.",
    awaiting: Awaiting {
        issues: &[12252],
        cases: &[r#"corpus-pr2975:"RSL Pdf Tests""#],
        since: "2026-12-27",
    },
}
