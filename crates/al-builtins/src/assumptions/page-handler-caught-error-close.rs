PageHandlerCaughtErrorClose => {
    id: "page-handler-caught-error-close",
    assumed: "A PageHandler or ModalPageHandler closes the page as with nothing caught also when the error was caught by code other than the handler and the procedures it calls: a page trigger, a table trigger or a subscriber that ran since Page.Run started or since the RunModal handler started (al-vm pages/page_run_close.rs `page_run_cell`, pages/document_handler_error.rs `close_after_own_handler_error`). The handler's own catches are pinned: asserterror, a TryFunction, two errors, ClearLastError after the catch, Codeunit.Run or JsonObject.ReadFrom with its result used, a procedure of the handler that catches, on the card by object id, the card from a Page variable, the list, the wizard, the document and the card and list run by Page.RunModal (CemHandlerCaughtErrors.al, CemPageHandlerCaughtTests.al, CemDocumentCaughtTests.al, CemRunCaughtWaysTests.al). The runner does not tell who caught the error (the session's count of caught errors, caught_errors.rs), so every such close after that count moved is flagged, the pinned catches of the handler included.",
    tests: "No Microsoft test. The handler's own catches: tests/al-language/pages/close-errors/CemHandlerCaughtErrors.al:150-:433, CemPageHandlerCaughtTests.al, CemDocumentCaughtTests.al and CemRunCaughtWaysTests.al:158-:403 (pinned). A catch by a page or table trigger is not measured.",
    probe: "Probe queued (al-runner issue 8729): CemHandlerCaughtErrors.al's pages with OnOpenPage, OnAfterGetCurrRecord and a control's OnValidate that catch an error with asserterror before the handler raises or returns; the close's triggers, how the call ends and the rows, against the cells with nothing caught.",
    awaiting: Awaiting {
        issues: &[8729],
        files: &["tests/al-language/pages/close-errors/CemTriggerCaughtTests.al"],
        since: "2026-11-29",
    },
}
