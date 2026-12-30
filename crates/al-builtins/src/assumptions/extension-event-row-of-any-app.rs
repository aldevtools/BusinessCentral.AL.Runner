ExtensionEventRowOfAnyApp => {
    id: "extension-event-row-of-any-app",
    assumed: "The Event Subscription row of a subscriber to an event that a table or page extension declares does not depend on the event procedure's access modifier (local, internal, public), on IncludeSender, on the subscriber's app (with or without internalsVisibleTo) or on the base object's app: Event Type Integration or Business as declared, Publisher Object Type and ID of the base object, Published Function the event's name, Active Yes, Error Information blank (al-vm platform/ext_event_row.rs). For the base object, Event Type, Skip flags and manual cells of ROW_CELLS but the report one, and of ASSUMED_ROW_CELLS (those rest on extension-event-subscriber-active too). Exactly one extension declares the name, the subscriber's element is '' and its codeunit states neither Subtype nor SingleInstance. A report extension's event, GlobalVarAccess, a business event with IncludeSender, mixed Skip flags and InternalEvent stay refused outside their pinned cells.",
    tests: "Corpus PR 2787 (codeunit 80094, subscriber in another app: local, internal, public, with sender, business, both Skip flags true, unbound manual, three apps, Base Application's Item Journal Line and Error Messages). al-runner issue 8557: the reporter's real-BC readings of internal events with and without IncludeSender on Customer. A local BC probe of standalone apps: a Base Application table extended by one app, local, internal and public events with and without IncludeSender, subscribers in the extension's app, an internalsVisibleTo friend and a third app, all 18 rows alike.",
    probe: "Corpus PR 2787, events/general/ExtensionEventSubscriberOtherApp.al. Still to be written: the Base Application table that one app extends and another app subscribes to (internal with IncludeSender), the same app's internal and public events, and a page event with IncludeSender.",
    awaiting: Awaiting {
        issues: &[8557],
        cases: &[
            r#"corpus-pr2787:"EVT ESX Row Tests"/EventRow_XaTable_Internal_Active"#,
        ],
        since: "2026-12-30",
    },
}
