TrapPageEditablePreset => {
    id: "trap-page-editable-preset",
    assumed: "`Editable(x)` on a Page variable before it runs applies to the page that run opens, whatever its page type, parts, actions, source table or properties: after OnInit the page is read-only for `false` and editable for `true`, through a `TestPage.Trap()`, a PageHandler or a ModalPageHandler; a Worksheet set to `false` reads `TestPage.Editable()` Yes and its fields No. The run consumes the value, so a later run of the variable opens as the page says. Flagged: such a run. With no such call, a non-modal `Page.Run` of a Card keeps what OnInit assigned to `CurrPage.Editable(false)`; a `TestPage.Open*`, a RunObject action and a RunModal forget it. Flagged: such a Page.Run.",
    tests: "No Microsoft test. The reporter of al-runner issue 10770 measured it on every BC version of the corpus run (PR 2209).",
    probe: "Corpus PR 2209 (open), tests/al-language/pages/run-modal/PageVariableEditableTrap.al, codeunit \"LT PTR Tests\": Src_Trap, NoSrc_Trap, Src_Trap_NoEditableCall (control, YYY), Src_Handler (control, NNN). Corpus PR 2511 (open), testpage/open-modes/, \"PAG OMa PresetsAndCreate\": the Editable_PresetOnPageVariable_* tests.",
    awaiting: Awaiting {
        issues: &[10770],
        cases: &[
            r#"corpus-pr2209:"LT PTR Tests""#,
            r#"corpus-pr2511:"PAG OMa PresetsAndCreate""#,
        ],
        since: "2026-12-13",
    },
}
