PageBindingTrapClose => {
    id: "page-binding-trap-close",
    assumed: "A manual binding held through the globals of a page whose instance only a TestPage.Trap() leads to (Page.Run(Id, Rec) and Trap(), or a Page variable's trapped Run) ends when the TestPage closes. The holder is a global of the page or of a part (bound by a trigger, an action or a procedure before the Run), or of a page extension (bound by its OnOpenPage, its action or its procedure before the Run). Page types of the root page: Card, List, NavigatePage, Document, ListPlus, Worksheet, StandardDialog, ConfirmationDialog; another type keeps the binding. A close that is refused keeps it. A binding whose holder was not pinned before the trapped Run is not moved to the TestPage's page. Every later event of the bound codeunit's subscriber in the same test codeunit is marked.",
    tests: "No Microsoft test. The repro of al-runner issue 12352.",
    probe: "Corpus PR 3012 (open), tests/al-language/pages/page-variable-runs/PageRunTrappedHeldBinding.al and PageRunTrappedHeldBindingTypes.al, and corpus PR 3017, pages/page-variable-runs/PageRunRecordHeldBinding.al.",
    awaiting: Awaiting {
        issues: &[12352],
        cases: &[r#"corpus-pr3012:"PTH Held Binding Tests""#, r#"corpus-pr3012:"PTX Held Binding Type Tests""#, r#"corpus-pr3017:"PVK P8""#],
        since: "2026-12-28",
    },
}
