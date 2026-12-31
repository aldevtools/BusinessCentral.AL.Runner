PageExpressionControlSetValueAfterUnpinnedCall => {
    id: "page-expression-control-set-value-after-unpinned-call",
    assumed: "TestField.SetValue on a Text, Decimal or Boolean control bound to an expression (a field of a page record variable), outside the repeater, on a page over a database table with one Integer key, without OnAfterGetRecord and OnAfterGetCurrRecord, that the test opened with OpenEdit (or a ListPart without a link on a Card opened so). After New() with only the key typed, on a Card, List or ListPart with or without DelayedInsert and on a Document without it, and with nothing typed on a Card without DelayedInsert, the new row is inserted before the control's OnValidate. With nothing typed on a List, a ListPart or a DelayedInsert Card nothing is inserted. A duplicate key or an Error of the table's OnInsert (no OnInsertRecord on the page) lets OnValidate run, then the insert runs again and SetValue raises that error in the TestValidation text that names no field; Close saves nothing. After Last, Previous or an action that calls at most CurrPage.Update(false), on a List without DelayedInsert, the write is the ordinary one on the current row.",
    tests: "The outside suite of al-runner issue 11887 calls SetValue on an expression control after New().",
    probe: "SetValue on an expression control after New(), Last, Previous and an action, with the trigger log, Rec, xRec and the stored rows: PLACEHOLDER, the corpus pull request is not open yet.",
    awaiting: Awaiting {
        issues: &[11887],
        cases: &["PLACEHOLDER-corpus-pull-request-of-12739"],
        since: "2026-12-31",
    },
}
