ReportLayoutListPropertyRows => {
    id: "report-layout-list-property-rows",
    assumed: "In the table Report Layout List, a layout property of a reportextension (RDLCLayout, WordLayout or ExcelLayout, the LayoutFile as written) is one row of the report it extends, next to the rows of the base report and of other extensions, in the order of the Name, with the extended report's id and none under the extension's own id; every such row has the Name as Caption, Layout Multiple Data Sheets 0 (the enum's Default) and the app that declares the property as Application ID, the base report's property row too. Only for a base report with `UseRequestPage = false`, no `ProcessingOnly` and no `DefaultLayout`, and an extension of the app of that report; the columns of a base report's row are served only next to such an extension row. An extension of another shape gives no row, and a base report alone keeps main's row. All nine pairs of one base kind and one extension kind are measured. Also only when every extension of the report is of its app, has a layout property and no rendering section, the base report has at most one layout property, and no two properties name one file; else no extension row.",
    tests: "No Microsoft test. Issue 10994 (the reporter's repro: a reportextension with an RDLCLayout on a report without layout).",
    probe: "Cells ReportLayoutList_* of \"LT RLP Layout List Tests\" (corpus pull request 2510); the pairs base Word and extension RDLC, base RDLC and extension Excel, base Excel and extension Word were measured on a local Business Central and are in this work's corpus pull request.",
    awaiting: Awaiting {
        issues: &[10990, 10994],
        cases: &["no-open-probe:LtRlpLayoutListTests"],
        since: "2026-12-20",
    },
}
