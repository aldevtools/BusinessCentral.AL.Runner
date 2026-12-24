DialogCloseRefused => {
    id: "dialog-close-refused",
    assumed: "A StandardDialog, Card, List or ConfirmationDialog without parts, that holds no manual binding, around a close OnQueryClosePage refuses, and a StandardDialog or Card around a handler's close or an allowed Run (al-vm pages/platform_close.rs). A refused close never fails Run or RunModal: the call returns, RunModal answers None and OnClosePage does not run. The last error is then FormCloseNotAllowed; an allowed close leaves an older error. After a Run, refused or allowed, the globals of the Page variable are blank; after a refused RunModal they keep their values. A second Run opens a new page. A second RunModal or Run after a refused RunModal raises `A page with the identical handle has previously been registered.`, code InvalidFormHandle; that error releases the handle, and so does Clear, which runs OnQueryClosePage once more, as Close() does while the handle stands. A TestPage.Close() in the handler of a RunModal makes it raise that the page has already been closed, whether the close was refused or allowed. A refused TestPage.Close() in the handler of a Run leaves FormCloseNotAllowed as the last error. A refusal by the page's trigger, an extension's trigger or a subscriber gives the same result. A List run by a variable's RunModal without lookup mode is asked with OK by TestPage.Close(); a StandardDialog run non-modally in lookup mode is asked with LookupCancel at the platform's close.",
    tests: "No Microsoft test. The repro of al-runner issue 10549; corpus PR 2412 (merged), tests/al-language/pages/dialog-close-refused/DialogCloseRefused.al; corpus PR 2634, tests/al-language/pages/refused-close-matrix.",
    probe: "Corpus PR 2634 (open), tests/al-language/pages/refused-close-matrix, and corpus PR 2412 (merged, not yet in the pinned corpus), tests/al-language/pages/dialog-close-refused/DialogCloseRefused.al.",
    awaiting: Awaiting {
        issues: &[10549],
        cases: &[r#"corpus-pr2412:"CRD Close Tests""#],
        since: "2026-12-23",
    },
}
