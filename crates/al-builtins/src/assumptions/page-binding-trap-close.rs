PageBindingTrapClose => {
    id: "page-binding-trap-close",
    assumed: "A manual binding held through the globals of a page whose instance only a TestPage.Trap() leads to (Page.Run(Id, Rec) and Trap(), the page's own trigger or an action binding; or a Page variable whose codeunit bound before its trapped Run) ends when the TestPage closes. A close that is refused keeps it. No page type is read (measured: Card, List, NavigatePage). A binding whose holder was not pinned before the trapped Run is not moved to the TestPage's page. Marked on an event of the bound codeunit raised after the end, while the page is still referenced.",
    tests: "No Microsoft test. The repro of al-runner issue 12352.",
    probe: "Corpus PR 3012 (open), tests/al-language/pages/page-variable-runs/PageRunTrappedHeldBinding.al, and corpus PR 3017 (open), pages/page-variable-runs/PageRunRecordHeldBinding.al.",
    awaiting: Awaiting {
        issues: &[12352],
        cases: &[r#"corpus-pr3012:"PTH Held Binding Tests""#, r#"corpus-pr3017:"PVK P8""#],
        since: "2026-12-28",
    },
}
