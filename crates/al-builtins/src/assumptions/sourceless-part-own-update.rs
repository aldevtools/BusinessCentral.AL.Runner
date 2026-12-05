SourcelessPartOwnUpdate => {
    id: "sourceless-part-own-update",
    assumed: "A CardPart without a source table, shown in the FactBoxes area of a List with a source table that the test opened with OpenView, whose procedure the List's action calls and that runs CurrPage.Update(false), keeps no view (it has no Rec), runs no trigger at that Update, and then shows the page globals the procedure set (al-vm pages/no_source_events.rs `no_source_part_own_update`). Only a part that declares no row trigger (OnAfterGetCurrRecord, OnAfterGetRecord, OnFindRecord, OnNextRecord), has no page extension, no subscriber to its events and no parts of its own, on a host that declares neither OnAfterGetCurrRecord nor OnAfterGetRecord. Every other such Update (another argument, route, open mode, page type, area, a hidden part, a part or host with those triggers) is refused.",
    tests: "No Microsoft test. The repro of al-runner issue 10340 (a List over a stored table with a FactBox CardPart without a source table; the List's action calls the part's procedure, which sets a global and runs CurrPage.Update(false); the test reads the part's field) passes on a local BC 29.1 container: the part shows the text.",
    probe: "A corpus probe next to testpage/TestPageNoSrcPart_Tests.al: a part without a source table that runs its own CurrPage.Update(false), Update(true) and Update() from a procedure its host's action or a host control's OnValidate calls, after OpenView and OpenEdit, on a List, a Card with and without OnAfterGetCurrRecord and a host without a source table, in the FactBoxes and Content areas, hidden, as a ListPart, with the part's row triggers and a subscriber to its events, the host row edited, an error after the Update, and the triggers logged.",
    awaiting: Awaiting {
        issues: &[10340],
        cases: &["no-open-probe:TestPageNoSrcPartOwnUpdate"],
        since: "2026-12-05",
    },
}
