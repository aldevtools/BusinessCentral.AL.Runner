ReportPreviewOpenLayoutFormatError => {
    id: "report-preview-open-layout-format-error",
    assumed: "On the majors where al_version::report_preview_open_raises answers true, these opens raise \"The identifier 'ReportLayoutFormat' could not be found.\" with the code Expression before the page shows, and the TestPage stays not open: a TestPage's OpenEdit, OpenView or OpenNew of a ReportPreview page; a TestPage's open of a Card page with a source table, no trigger, no extension and no subscriber that has a ReportPreview page as a part; Page.Run of a ReportPreview page by id without a record into a Trap of its TestPage. On every major, a static Page.RunModal by id without a record of a ReportPreview page, when the test bound no ModalPageHandler for the page, is answered as a request page: with no RequestPageHandler bound for the report whose id is the page's id it raises 'Unhandled UI: RequestPage <id>' with the code MissingUIHandler; with one, on the majors where the open raises, the handler counts as executed, does not run, and the open raises; on the other majors the handler runs once and RunModal returns Cancel when the handler does not read its TestRequestPage. Page.Run and Page.RunModal are served for a page with a source table, no trigger, no extension and no subscriber.",
    tests: "No Microsoft test. Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/1913 (open), testpage/ReportPreviewOpen.al, measured on a local BC 27.5, 28.5 and 29.0 (79 of 79 pass on each): the TestPage opens :568, :593, :618 and their page variants :643-2148 (layout, rows 0, 1 and 3, SourceTableTemporary, SourceTableView, Editable, InsertAllowed, triggers, no source table, extension, subscriber), a page of a dependency app :2583, Trap with Page.Run :2194, the state after the raised open :2255-2364, the Card host :2415 and :2436, Page.RunModal :2486, :2500, :2530. Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/1538 (merged at 703ba05e, not yet pinned), testpage/GetFieldByControlId.al:2648 ReportPreview_GetFieldMissingId.",
    probe: "Pin corpus PR 1913 with a corpus bump; then turn al_version::report_preview_open_raises into a gate with ReportPreviewOpen.al:568 as its evidence and delete this entry. Not measured, main's result kept: Page.RunModal with a ModalPageHandler bound for the page (on a standalone app the handler is never called and RunModal raises 'Unhandled UI: RequestPage <id>'; a passing corpus test cannot hold it), a RequestPageHandler that reads its TestRequestPage, GetLastErrorCallStack after the raised open, DeleteAllowed and ModifyAllowed. Measured and not served here (main's result kept, a follow-up): on BC 29 OpenNew of the Editable = false, InsertAllowed = false and no-source-table pages (:1218, :1293, :1593) and the Card host's errors (:2415, :2436).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr1913:"LT RPO Rows Tests""#,
            r#"corpus-pr1913:"LT RPO Run Tests""#,
            r#"corpus-pr1913:"LT RPO State Tests""#,
            r#"corpus-pr1913:"LT RPO RunModal Tests""#,
            r#"corpus-pr1913:"LT RPO Dep Tests""#,
            r#"corpus-pr1538:"LT GFI Kinds Tests"/ReportPreview_GetFieldMissingId"#,
        ],
        since: "2026-12-03",
    },
}
