ReportLayoutListPropertyRows => {
    id: "report-layout-list-property-rows",
    assumed: "In the table Report Layout List, a layout property of a reportextension (RDLCLayout, WordLayout or ExcelLayout, the LayoutFile as written) is one row of the report it extends, next to the rows of the base report and of other extensions, in the order of the Name, with the extended report's id and none under the extension's own id; every such row has the Name as Caption, Layout Multiple Data Sheets 0 (the enum's Default) and the app that declares the property as Application ID, the base report's property row too. Only for a base report with `UseRequestPage = false`, no `ProcessingOnly` and no `DefaultLayout`, and an extension of the app of that report; the columns of a base report's row are served only next to such an extension row. An extension of another shape gives no row, and a base report alone keeps main's row. Pairs of base and extension kinds not measured by a cell (base WordLayout with extension RDLCLayout, base RDLCLayout with extension ExcelLayout, base ExcelLayout with extension WordLayout) are served by the union of the cells that measure the other six pairs.",
    tests: "No Microsoft test. Issue 10994 (the reporter's repro: a reportextension with an RDLCLayout on a report without layout).",
    probe: "Cells of corpus:\"LT RLP Layout List Tests\" (ReportLayoutList_*) on the local corpus branch p1219-report-layout-props (4a6d29ad0), green on a local Business Central of BC 27, 28 and 29; no corpus pull request open yet.",
    awaiting: Awaiting {
        issues: &[10990, 10994],
        cases: &["no-open-probe:LtRlpLayoutListTests"],
        since: "2026-12-20",
    },
}
