TableValidateEmptyError => {
    id: "table-validate-empty-error",
    assumed: "Error('') out of the table validation that a TestPage SetValue runs on a control bound to a Boolean, Text, Code, Integer, Decimal or Date field of Rec. Raised by: the field's OnValidate (also after a Confirm answered No, after writing a row of another table with or without a Commit, after changing another field of Rec with or without Rec.Modify), an OnBeforeValidateEvent or OnAfterValidateEvent subscriber of the table or the page, a table or page extension's modify OnBeforeValidate or OnAfterValidate trigger, or the OnValidate of a table extension field. Page: a List, Card, Worksheet or Document, a ListPart in a Card or Document, or a CardPart in a Card, with a stored or a temporary source table, on a row that exists, after OpenNew, after New with a key typed, and on a List, Card, Worksheet or ListPart also after New without one, with or without an OnValidate trigger on the control. Then the SetValue ends without an error, the control's trigger does not run (one that called Rec.Validate does not go on after it), the control shows the value from before, the field does not take the new value, writes made before the error stay, changes to other fields of Rec are undone and the last error has an empty text and code NSValidateField:Dialog. A control without its own OnValidate on a List, a Card or a ListPart in a Card is pinned and carries no mark.",
    tests: "No Microsoft test. al-runner issue 10010 (reporter's repro on BC). Corpus PR 2605 (open): tests/al-language/pages/empty-error-text/TableValidateEmptyError.al, TableValidateEmptyErrorRows.al and TableValidateEmptyErrorCells.al, measured on a local BC.",
    probe: "Corpus PR 2605. Not measured: another value type, another page type, a part in another host or a part of a part.",
    awaiting: Awaiting {
        issues: &[10010],
        cases: &[r#"corpus-pr2605:"EET Tog Tests""#, r#"corpus-pr2605:"EEW Tests""#, r#"corpus-pr2605:"EEC Tests 0""#],
        since: "2026-12-23",
    },
}
