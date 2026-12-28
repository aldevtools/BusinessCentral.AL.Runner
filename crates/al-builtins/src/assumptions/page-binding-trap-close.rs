PageBindingTrapClose => {
    id: "page-binding-trap-close",
    assumed: "One rule: a manual binding held through the globals of a page whose instance only a TestPage.Trap() leads to (Page.Run(Id, Rec) and Trap(), or a Page variable's trapped Run) ends when that page ends. It ends when the TestPage closes, and when the open page is dropped with its last variables (a helper returns, the test method ends). Page types of the root page: Card, List, NavigatePage, Document, ListPlus, Worksheet, StandardDialog, ConfirmationDialog; another type keeps the binding. Holders: a global of the page or of a page extension, bound by OnOpenPage, by an action (not measurable on StandardDialog and ConfirmationDialog, where a TestPage finds no action) or by a procedure before the Run; also a global of a part or of that part's page extension: a ListPart on a root page of each listed type and a CardPart on a Card, bound by the part's OnOpenPage (static and Page variable Run) or by a procedure of the root page through CurrPage.<part>.Page before the Run, and ended by TestPage.Close, by a helper's return and by the end of the test method. Not served here: Clear of an open TestPage is refused. A close that is refused keeps the binding. A binding whose holder was not pinned before the trapped Run is not moved to the TestPage's page. Every later event of the bound codeunit's subscriber in the same test codeunit is marked.",
    tests: "No Microsoft test. The repro of al-runner issue 12352.",
    probe: "Corpus PR 3012 (open), tests/al-language/pages/page-variable-runs/PageRunTrappedHeldBinding.al, PageRunTrappedHeldBindingTypes.al and PageRunTrappedHeldPartBinding.al, and corpus PR 3017, pages/page-variable-runs/PageRunRecordHeldBinding.al.",
    awaiting: Awaiting {
        issues: &[12352],
        cases: &[r#"corpus-pr3012:"PTH Held Binding Tests""#, r#"corpus-pr3012:"PTX Held Binding Type Tests""#, r#"corpus-pr3012:"PTX Held Part Binding Tests""#,r#"corpus-pr3017:"PVK P8""#],
        since: "2026-12-28",
    },
}
