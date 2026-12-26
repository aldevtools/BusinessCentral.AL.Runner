HostVariableEditPartRead => {
    id: "host-variable-edit-part-read",
    assumed: "A top-level ListPlus runs modal as a lookup on a stored row and shows ListParts linked by fields. The test sets one control that is bound to a page variable, its only call on the page but for value reads; the SetValue leaves Rec as it was, and its OnValidate either turns a part visible, which reads its rows as the validate ends, or asks nothing of the parts (no CurrPage.Update, no part hidden by its Visible expression, no write to the part's table) no page code took the part's page (CurrPage.<part>.Page) since the host opened, and the part has no page extension and no subscriber. The first value read of a field of that part then saves nothing and runs no trigger. No other part was reached before. The ListPlus declares OnOpenPage alone or no trigger, and InsertAllowed, ModifyAllowed and DeleteAllowed are all false or none of them is declared; no part declares OnAfterGetCurrRecord (runner issue 11574). Not covered: a part that the validate asks for an Update or whose page AL code took, a CardPart, and a part with a page extension or a subscriber (where it turns visible BC shows the same value there and also saves nothing, but the runner lacks the reads that BC runs inside the validate), a host on a new row, a SetValue of a control bound to a field of Rec, also with the value the field has, and an OnValidate that changes Rec.",
    tests: "(none seen)",
    probe: r#"corpus-pr2922:"LT R1B VIdle Tests" (corpus PR 2922, the OnValidate that asks nothing) and corpus-pr2906:"LT SFL Tests" (corpus PR 2906): the trigger log of the first Value() on a part after a SetValue of a page variable of its host, on each major."#,
    awaiting: Awaiting {
        issues: &[12055],
        cases: &[r#"corpus-pr2906:"LT SFL Tests""#],
        since: "2026-12-26",
    },
}
