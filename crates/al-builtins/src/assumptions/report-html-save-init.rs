ReportHtmlSaveInit => {
    id: "report-html-save-init",
    assumed: "The Html save of a report whose RDLC layout cannot give Html (one RDLC layout, or a rendering section with an RDLC default and a Word layout) runs OnInitReport and then gives the unsupported-format error: the used form answers false, the statement form raises it. A report variable ran OnInitReport at its first use. An error in OnInitReport replaces the format error; after CurrReport.Quit the save answers false with no error and a statement goes on. Writes of OnInitReport stay. CurrReport.TargetFormat() in that run of OnInitReport is None. A reportextension without its own layout changes nothing. Refused as a statement: a parameters string, request page code, ProcessingOnly, a layout of a reportextension. Kept without this id: the used form's answer where OnInitReport does not run.",
    tests: "corpus PR 3119 (open), codeunit 98950 \"H8 Html Save Tests\": Rdlc_Stream_Html, Rdlc_Statement_Html, Rdlc_RecordRef_Html, Rdlc_RecordRefStatement_Html, Rdlc_VariableStatement_Html, Rdlc_SaveAsHtml, Rdlc_SaveAsHtmlStatement, Legacy_Stream_Html, RdlcWord_Stream_Html, InitError_Stream_Html, InitError_Statement_Html, InitQuit_Stream_Html, InitQuit_TryFunction_Html, InitWrite_Stream_Html, Ext_Stream_Html. al-runner issue 8074, the reporter's table.",
    probe: "datatypes/report/saveas/H8HtmlSaveTests.al of corpus PR 3119 (open). Still to measure: a row written by OnInitReport with the save inside a TryFunction, request page triggers, ProcessingOnly, a parameters string, a report without a layout (ReportNoLayout).",
    awaiting: Awaiting {
        issues: &[8074],
        cases: &[r#"corpus-pr3119:"H8 Html Save Tests""#],
        since: "2026-12-30",
    },
}
