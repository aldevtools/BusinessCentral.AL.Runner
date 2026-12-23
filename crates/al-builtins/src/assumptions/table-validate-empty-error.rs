TableValidateEmptyError => {
    id: "table-validate-empty-error",
    assumed: "Error('') out of the table validation that a TestPage SetValue runs on a control bound to a field of Rec (the field's OnValidate, also after a Confirm answered No, or an OnBeforeValidateEvent or OnAfterValidateEvent subscriber), with or without an OnValidate trigger on the control, on a List, Card, Worksheet or Document page, a ListPart in a Card or Document, or a CardPart in a Card: the SetValue ends without an error, the control's trigger does not run, the control shows the old value, the row keeps it and the last error has an empty text and code NSValidateField:Dialog. A control without its own OnValidate on a List, a Card or a ListPart in a Card is pinned and carries no mark.",
    tests: "No Microsoft test. al-runner issue 10010 (reporter's repro on BC). Corpus PR 2605 (open): tests/al-language/pages/empty-error-text/TableValidateEmptyError.al, measured on a local BC of each of the three supported majors.",
    probe: "Corpus PR 2605. Not measured: another page type, a part in another host or a part of a part.",
    awaiting: Awaiting {
        issues: &[10010],
        cases: &[r#"corpus-pr2605:"EET Tog Tests""#],
        since: "2026-12-23",
    },
}
