NoSourceListLookupRecord => {
    id: "no-source-list-lookup-record",
    assumed: "A page without a SourceTable handed a record (al-vm pages/open/page_open.rs `no_source_refuses_rec`): Page.Run and Page.RunModal fail before anything opens with 'The table IDs do not match.' (code TableIdMismatch); no trigger, event or handler runs. Any record counts: a Record variable, a temporary one, a Variant that holds a Record or a RecordRef, with or without a field argument, in every call form. The page is a List, Card or Worksheet named by its id, or (id 0) a List with Editable unset or false taken from the table's LookupPageId. Page kinds and record carriers are composed: the probe measured every carrier on the List with Editable unset or false, and a Record variable and a Variant holding one on the Editable = true List, the Card and the Worksheet. Page.RunModal(Id) of a List without a SourceTable with Editable = false opens as the same page with Editable unset does (al-vm pages/open/empty_view_open.rs `empty_open_hand_back`). Every other page without a SourceTable keeps main's answer; where main panicked reading the page's missing Rec (Page.RunModal(0, Rec) with its result used, after a TestPage handler answered) the run is refused as not pinned (`no_source_hand_back_unmeasured`).",
    tests: "No Microsoft test run on BC for this shape here. The probe's cells ran on BC (merged on the corpus, not pinned yet).",
    probe: "Corpus PR 2024, tests/al-language/events/page-events/NoSourceListLookupRecord.al, codeunit 97829 LT SLR Tests: Unset_ and False_ RunModalIdRec (result used, statement, in an If, with and without a row), RunIdRec: TableIdMismatch; False_RunModalId_OK/Cancel: opens, action and event log. Corpus PR 2457 (branch probe-page-run-record-argument), tests/al-language/events/page-events/PageRunRecord{False,Unset,Other,Id0Lookup}.al, codeunits 92670-92673: every carrier and call form above, TableIdMismatch, the same on a local BC of each supported major. Not measured: other page types, id 0 with a LookupPageId page that is not a List with Editable unset or false.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr2024:"LT SLR Tests""#,
            r#"corpus-pr2457:"LT PRR Explicit False""#,
            r#"corpus-pr2457:"LT PRR Explicit Unset""#,
            r#"corpus-pr2457:"LT PRR Explicit Other""#,
            r#"corpus-pr2457:"LT PRR Id0 Lookup""#,
        ],
        since: "2026-12-21",
    },
}
