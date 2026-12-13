TrapPageEditablePreset => {
    id: "trap-page-editable-preset",
    assumed: "`Editable(false)` on a Page variable of a Card whose controls are fields and groups before `Page.Run`, with a `TestPage.Trap()` of that page in place, opens the trapped page read-only: `TestPage.Editable()` and the `Editable()` of every field read No, with a source table (page, \"No.\" and a page-variable field: NNN) and without one (page and field: NN), as through a PageHandler. Flagged: such a trapped run. `Editable(true)` before the run, a page type other than Card, a second trapped run of the variable, a Card with a part or an action and a RunModal stay as before.",
    tests: "No Microsoft test. The reporter of al-runner issue 10770 measured it on every BC version of the corpus run (PR 2209).",
    probe: "Corpus PR 2209 (open), tests/al-language/pages/run-modal/PageVariableEditableTrap.al, codeunit \"LT PTR Tests\": Src_Trap, NoSrc_Trap, Src_Trap_NoEditableCall (control, YYY), Src_Handler (control, NNN).",
    awaiting: Awaiting {
        issues: &[10770],
        cases: &[r#"corpus-pr2209:"LT PTR Tests""#],
        since: "2026-12-13",
    },
}
