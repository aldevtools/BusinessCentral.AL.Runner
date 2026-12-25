GoToKeyThenVariableSetValue => {
    id: "go-to-key-then-variable-set-value",
    assumed: "SetValue on a field with an OnValidate of the page, bound to a page variable, as the next call but Value reads after a TestPage.GoToKey that moved a List page, or on the marked rows an action left (`marked-only-action-rows`), where the field may also be bound to a field of Rec: the page runs OnAfterGetRecord for the row shown before the OnValidate when it ran it for another row last, and the action after it reads the row once. A call before an action finds no GoToKey left to read for; after an action that leaves MarkedOnly off the GoToKey counts again. The page declares OnAfterGetRecord, no OnAfterGetCurrRecord, OnFindRecord or OnNextRecord, and is no part.",
    tests: "No Microsoft test: al-runner issue 10550.",
    probe: "Corpus pull request 2655 (open), pages/marked-only-action-matrix/MarkedOnlyActionMatrix.al, the cells that mark two and three rows through a page variable's field after GoToKey. Corpus pull request 2675 (open), codeunit 76411: a field of Rec, `MarkedOnly_ActionWithShownPart_ReadsThePartAgain`; a page variable field on a list with no part, a shown part and a linked part, `VarSetValue_*_Plain_*`: the page variable and the row read agree with BC up to the final OK, and the reads of the parts are the runner's answer without this entry.",
    awaiting: Awaiting {
        issues: &[10550],
        cases: &[r#"corpus-pr2655:"MOA T 76613"/B_ctl_agr_m1"#, r#"corpus-pr2655:"MOA T 76614"/B_ctl_agr_m3"#, r#"corpus-pr2675:"REC MarkedMoves Tests"/VarSetValue_NoPart_Plain_OtherRow"#, r#"corpus-pr2675:"REC MarkedMoves Tests"/VarSetValue_NoPart_Plain_SameRow"#, r#"corpus-pr2675:"REC MarkedMoves Tests"/VarSetValue_ShownPart_Plain_OtherRow"#, r#"corpus-pr2675:"REC MarkedMoves Tests"/VarSetValue_ShownPart_Plain_SameRow"#, r#"corpus-pr2675:"REC MarkedMoves Tests"/VarSetValue_LinkedPart_Plain_OtherRow"#, r#"corpus-pr2675:"REC MarkedMoves Tests"/VarSetValue_LinkedPart_Plain_SameRow"#],
        since: "2026-12-24",
    },
}
