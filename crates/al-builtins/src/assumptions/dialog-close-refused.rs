DialogCloseRefused => {
    id: "dialog-close-refused",
    assumed: "A Page variable's run of a page without a source table and without parts whose own OnQueryClosePage answers false to the close the platform asks (al-vm pages/platform_close.rs). A Run() with no other call on the page returns without an error, the page is gone and OnClosePage does not run: of a StandardDialog whatever the handler did, of a Card only when no close the handler itself asked for was refused. A second Run() of that variable opens a new instance with blank variables. A second RunModal() after such a refused RunModal() of a StandardDialog not in lookup mode raises before any trigger, `A page with the identical handle has previously been registered.`, code InvalidFormHandle. A TestPage.Close() the page allows in the ModalPageHandler of a StandardDialog run modally by its variable makes RunModal raise, as for the static run (pages/rows.rs `answer_page`).",
    tests: "No Microsoft test. The repro of al-runner issue 10549; corpus PR 2412 (merged), tests/al-language/pages/dialog-close-refused/DialogCloseRefused.al.",
    probe: "Corpus PR 2412 (merged, not yet in the pinned corpus), tests/al-language/pages/dialog-close-refused/DialogCloseRefused.al: the StandardDialog's Run with the handler doing nothing, OK, Cancel or Close (:164 to :233), its RunModal with TestPage.Close() (:426, :531), the Card's Run (:603), the second Run (:675) and the second RunModal (:699).",
    awaiting: Awaiting {
        issues: &[10549],
        cases: &[r#"corpus-pr2412:"CRD Close Tests""#],
        since: "2026-12-23",
    },
}
