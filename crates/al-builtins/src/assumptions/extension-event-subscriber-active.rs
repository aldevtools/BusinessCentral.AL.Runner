ExtensionEventSubscriberActive => {
    id: "extension-event-subscriber-active",
    assumed: "The Event Subscription row of a subscriber to a page extension's local `[IntegrationEvent(false, false)]`, the subscriber's element '', in these cells (al-vm platform/ext_event_row.rs). In each, exactly one extension declares the event under the name the subscriber writes, and the subscriber codeunit is in the extension's app and states neither Subtype nor SingleInstance nor EventSubscriberInstance = Manual. The whole row (Event Type Integration, Publisher Object Type and ID of the base page, Published Function the event's name, Active Yes, Error Information blank, one row per subscriber) when the base page is in the subscriber's app and is a List with both Skip flags false or both true, or a ListPart with both flags false (ASSUMED_ROW_CELLS; Number of Calls, and Active Manual Instances while an instance is bound, stay refused). Active Yes and a blank Error Information alone when the base page is a ListPart of another app and both Skip flags are true (ACTIVE_CELLS): a filter `Active = No` or `Error Information <> ''` leaves that row out, and every read that returns or counts it stays refused. Every other cell outside the pinned ROW_CELLS is refused.",
    tests: "Microsoft's Tests-Misc codeunit 134299 \"Test Partner Integration Event\", TestPartnerIntegrationEvent.Codeunit.al:157-172 TestAllSubscriptionsAreActive and :176-191 TestSubscriptionTableHasNoErrors, passing on real BC over Base Application's \"Serv. Integration Mgt.\".SetIsDocumentArchiveTable_OnAfterSetIsDocumentArchiveTable (pageextension 3997 of System Application's ListPart \"Retention Policy Setup Lines\") and \"Check Dimensions\".OnOpenRelatedRecord (pageextension 705 of the List \"Error Messages\"). al-runner issue 8060. SShadowS's real-BC reading of the List cell in al-runner issue 9625.",
    probe: "Corpus PR 1947, events/extension-events/ExtensionEventSubscriptionList.al:115-119 EEL_PageExtIntegration_ListSameApp: every column but the package id of the List cell, its Skip-flags-true neighbor and the ListPart neighbor of the same app, and the row counts (local BC of each supported major, then the corpus case in corpus CI). The ListPart of another app with both Skip flags true is not measured by a probe (it needs a fixture app of its own); it rests on the Microsoft test alone.",
    awaiting: Awaiting {
        issues: &[8060, 9625],
        cases: &[
            r#"corpus-pr1947:"EEL List Rows"/EEL_PageExtIntegration_ListSameApp"#,
        ],
        since: "2026-12-04",
    },
}
