EmailBodyRgbaStatedProperties => {
    id: "email-body-rgba-stated-properties",
    assumed: "The rgba replace of Email Message Impl. (email-body-rgba-replace-keeps-content) also runs on the Html of a Word layout report declared with DefaultLayout = Word and WordLayout, with one top-level data item on a table of the app and one or more items below it, when its declaration states any of these: on the top-level item DataItemTableView, RequestFilterFields and RequestFilterHeading; on an item with a DataItemLink also DataItemLinkReference and DataItemTableView; on an item on Integer a DataItemTableView of any text the run can apply, and DataItemLinkReference; IncludeCaption on a column; a labels block, also an empty one; UseRequestPage stated or not, and a request page without triggers; an OnInitReport trigger. Two forms: the answer used with no layout selection, and the statement with a RecordRef after an empty temporary selection. The body is replaced and is not empty; its text is not known, so the number of layout copies of a report with WordMergeDataItem is not served.",
    tests: "al-runner issue 6924: tests of an outside suite create an e-mail message from the saved body of such reports (they pass on BC).",
    probe: "Corpus pull request 2653 (open), \"RX Rvw Shape Tests\": 30 reports, three tests each, measured on the 28 series, minor 5, by a standalone app: the body is replaced in 60 of 60 cells. Not measured, refused as before: DefaultRenderingLayout with these properties, a report extension, a report trigger other than OnInitReport, a request page trigger, other data item or column properties.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2653:"RX Rvw Shape Tests""#],
        since: "2026-12-24",
    },
}
