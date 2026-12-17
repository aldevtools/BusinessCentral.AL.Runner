ModalHandlerErrorCloseOutsideLookup => {
    id: "modal-handler-error-close-outside-lookup",
    assumed: "A modal page run outside lookup mode by a Page variable's RunModal() (no LookupMode call, or LookupMode(false)), of page type Worksheet, Card, List or Document, with one open ListPart, left open by a ModalPageHandler that raised an error (its own Error, code Dialog, or an action of the page it invoked, code TestWrapped:Dialog), is closed by the platform as the measured cells show: the part's OnQueryClosePage (when it declares one) gets CloseAction None, then the page's gets OK, both allow the close, and RunModal raises the handler's error (al-vm pages/modal_close_outside_lookup.rs). A close that either trigger refuses, a page that is run another way (static Page.RunModal, Page.Run, a part), a page type of another kind, a part of another kind, more or fewer than one open part, a page extension that declares OnQueryClosePage and a subscriber to its close event keep the refusal.",
    tests: "No Microsoft test run on BC for this shape here. The reporter of al-runner issue 6924 (a partner suite) sends an e-mail from a test: page 13 Email Editor (Document, one ListPart that declares no OnQueryClosePage, run by a Page variable without LookupMode) is left open by a ModalPageHandler that invokes the Send action, whose code raises; the test passes on real BC.",
    probe: "Corpus PR 2350, tests/al-language/ui-handlers/WbModalHandlerCloseTests.al, codeunit 90605 LT WB Modal Close Tests: VarNoLookup_* and VarLookupFalse_* x Worksheet, Card, List x HandlerError, ActionError, Allowed: Part:None|Page:OK on BC 27.5, 28.5 and 29.0 (local observe). Document, with and without a source table, with a part that declares OnQueryClosePage and one that does not: corpus PR 0000 (same local observe, all three majors).",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2350:"LT WB Modal Close Tests""#],
        since: "2026-12-17",
    },
}
