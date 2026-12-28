PageBindingTrapClose => {
    id: "page-binding-trap-close",
    assumed: "One rule: a manual binding held through the globals of a page whose instance only a TestPage.Trap() leads to (Page.Run(Id, Rec) and Trap(), or a Page variable's trapped Run) ends when that page ends. It ends when the TestPage closes, and when the open page is dropped with its last variables (a helper returns, the test method ends). Page types of the root page: Card, List, NavigatePage, Document, ListPlus, Worksheet, StandardDialog, ConfirmationDialog; another type keeps the binding. Holders: a global of the page or of a page extension, bound by OnOpenPage, by an action (not measurable on StandardDialog and ConfirmationDialog, where a TestPage finds no action) or by a procedure before the Run; also a global of a part (measured with a Card host only, served on every listed type). Not served here: Clear of an open TestPage is refused. A close that is refused keeps the binding. A binding whose holder was not pinned before the trapped Run is not moved to the TestPage's page. Every later event of the bound codeunit's subscriber in the same test codeunit is marked.",
    tests: "No Microsoft test. The repro of al-runner issue 12352.",
    probe: "Corpus PR 3012 (open), tests/al-language/pages/page-variable-runs/PageRunTrappedHeldBinding.al and PageRunTrappedHeldBindingTypes.al, and corpus PR 3017, pages/page-variable-runs/PageRunRecordHeldBinding.al.",
    awaiting: Awaiting {
        issues: &[12352],
        cases: &[r#"corpus-pr3012:"PTH Held Binding Tests""#, r#"corpus-pr3012:"PTX Held Binding Type Tests""#, r#"corpus-pr3017:"PVK P8""#],
        since: "2026-12-28",
    },
}
