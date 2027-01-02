TrapPageEditablePreset => {
    id: "trap-page-editable-preset",
    assumed: "`Editable(x)` on a Page variable before it runs applies to the page that run opens, whatever its page type, parts, actions, source table or properties: after OnInit the page is read-only for `false` and editable for `true`, through a `TestPage.Trap()`, a PageHandler or a ModalPageHandler; a Worksheet, StandardDialog or NavigatePage set to `false` reads `TestPage.Editable()` Yes and its fields No. A non-modal run consumes the value (a RunModal leaves it on the variable, and its next RunModal opens locked again: corpus PR 2550, Seq_Dlg_ModalFalseThenReuse and Seq_Nav_ModalFalseThenReuse): when the page it opened closes, a later run of the variable and a later `TestPage.Open*` of the TestPage that trapped it open as the page says. With no such call, a non-modal `Page.Run` of a Card keeps what OnInit assigned to `CurrPage.Editable(false)`; a `TestPage.Open*`, a RunObject action and a RunModal forget it. Flagged: only an answer that differs from the one the runner gives when no run takes the value, a trapped page gets none and OnInit's assignment is forgotten (the page's editability after OnInit, `Editable()` of the variable, and a rule that asks whether a preset exists).",
    tests: "No Microsoft test. The reporter of al-runner issue 10770 measured it on every BC version of the corpus run (PR 2209).",
    probe: "Corpus PR 2209 (open), tests/al-language/pages/run-modal/PageVariableEditableTrap.al, codeunit \"LT PTR Tests\": Src_Trap, NoSrc_Trap, Src_Trap_NoEditableCall (control, YYY), Src_Handler (control, NNN). Corpus PR 2511 (open), testpage/open-modes/, \"PAG OMa PresetsAndCreate\": the Editable_PresetOnPageVariable_* tests.",
    awaiting: Awaiting {
        issues: &[10770],
        cases: &[
            r#"corpus-pr2209:"LT PTR Tests""#,
            r#"corpus-pr2511:"PAG OMa PresetsAndCreate""#,
            r#"corpus-pr2550:"PAG OMx DialogViewReuse""#,
        ],
        since: "2026-12-13",
    },
}
