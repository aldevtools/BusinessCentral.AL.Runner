NoSourceListLookupRecord => {
    id: "no-source-list-lookup-record",
    assumed: "A List page without a SourceTable whose Editable is unset or false (al-vm pages/open/page_open.rs `no_source_list`): Page.Run(Id, Rec) and Page.RunModal(Id, Rec) with the page's own id (not 0), a database record (not a temporary one) held by a Record variable (not a Variant that holds a RecordRef) and no field argument fail before anything opens with 'The table IDs do not match.' (code TableIdMismatch), whatever the record's rows and the page's Editable; no trigger, event or handler runs. Page.RunModal(Id) of such a page with Editable = false opens as the same page with Editable unset does (no panic reading a source it lacks; al-vm pages/open/empty_view_open.rs `empty_open_hand_back`). Every other page without a SourceTable (Card, Worksheet, Editable = true), a temporary record, a field argument, id 0 (the page from the table's LookupPageId), a Variant that holds a RecordRef and a TestPage.Close() in the handler keep main's answer; where main panicked reading the page's missing Rec (Page.RunModal with its result used on a page from LookupPageId or on a List with Editable = false) the open is refused as not pinned.",
    tests: "No Microsoft test run on BC for this shape here. The probe's cells ran on BC (merged on the corpus, not pinned yet).",
    probe: "Corpus PR 2024, tests/al-language/events/page-events/NoSourceListLookupRecord.al, codeunit 97829 LT SLR Tests: Unset_ and False_ RunModalIdRec (result used, statement, in an If, with and without a row), RunIdRec: TableIdMismatch; False_RunModalId_OK/Cancel: opens, action and event log. Not measured: Card, Worksheet, Editable = true, a temporary record, a field argument.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2024:"LT SLR Tests""#],
        since: "2026-12-21",
    },
}
