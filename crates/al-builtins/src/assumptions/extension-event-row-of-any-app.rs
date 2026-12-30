ExtensionEventRowOfAnyApp => {
    id: "extension-event-row-of-any-app",
    assumed: "The Event Subscription row of a subscriber to an event that a table or page extension declares does not depend on the event procedure's access modifier (local, internal, protected, public), on IncludeSender, on the subscriber's app (with or without internalsVisibleTo) or on the base object's app (the base page a Card, List or ListPart): Event Type Integration or Business as declared, Publisher Object Type and ID of the base object, Published Function the event's name, Active Yes, Error Information blank (al-vm platform/ext_event_row.rs). For the base object, Event Type, Skip flags and manual cells of ROW_CELLS but the report one, and of ASSUMED_ROW_CELLS (those rest on extension-event-subscriber-active too). Exactly one extension declares the name, the subscriber's element is '' and its codeunit states neither Subtype nor SingleInstance. A report extension's event, GlobalVarAccess, a business event with IncludeSender, mixed Skip flags and InternalEvent stay refused outside their pinned cells.",
    tests: "Corpus PR 2787 (codeunit 80094, subscriber in another app: local, internal, public, with sender, business, both Skip flags true, unbound manual, three apps, Base Application's Item Journal Line and Error Messages; page extension events local, internal and public on a Card). al-runner issue 8557: the reporter's real-BC readings of internal events with and without IncludeSender on Customer. Measured on a local BC only, standalone apps, no corpus case yet: page extensions of a Card, a List and a ListPart, each with a base page in the extension's app or in another app, local, internal, protected and public events with and without IncludeSender, subscribers in the extension's app, an internalsVisibleTo friend and a third app (pairwise, 72 rows), and protected table extension events (6 rows), all rows alike and all fired; a Base Application table extended by one app, local, internal and public events with and without IncludeSender (18 rows).",
    probe: "Corpus PR 2787, events/general/ExtensionEventSubscriberOtherApp.al. Still to be written there: the cells that are measured on a local BC only (protected events, a page event with IncludeSender, a ListPart outside one app, the Base Application table with a friend and a third app).",
    awaiting: Awaiting {
        issues: &[8557],
        cases: &[
            r#"corpus-pr2787:"EVT ESX Row Tests"/EventRow_XaTable_Internal_Active"#,
        ],
        since: "2026-12-30",
    },
}
