LookupOkOpenEditableAssigned => {
    id: "lookup-ok-open-editable-assigned",
    assumed: "OK of a page opened in lookup mode that shows no row, on a Worksheet, Card, Document, ListPlus or no-PageType page with a source table, a repeater of its own (no property but ShowCaption or Visible), not Editable = false, not InsertAllowed = false and no page extension, without OnFindRecord, run by a Page variable in lookup mode or by Page.RunModal(Id) or Page.RunModal(Id, Rec) (the record may be temporary, the page's own source table may not), where the page has DeleteAllowed = false or CurrPage.Editable was assigned by OnInit (once at most), by OnOpenPage or by an earlier run of the same page variable: OK is there unless the value before OnOpenPage (what the earlier run left, else Page.Editable(..) of the variable, else the OnInit value, else true) or the last assignment in OnOpenPage is false. A LookupMode call in OnOpenPage changes nothing: the page keeps the mode it opened in. ModifyAllowed = false changes nothing. On a Worksheet Page.Editable(..) and DeleteAllowed = false are not served together; on a Card Page.Editable(..) only as false and without DeleteAllowed = false; on a Document, ListPlus or no-PageType page neither Page.Editable(true) nor DeleteAllowed = false. A List page, a later assignment (a row trigger, an action), a LookupMode call in OnInit (also one that does not change the mode), an earlier run by Run or with a later assignment, a value an earlier run left together with Page.Editable(..) of the variable, Page.RunModal(0, Rec), a TableRelation lookup and every other shape keep the earlier rules. Where this rule changes the answer and those did not answer OK (they answered \"no OK\" or refused), also when the new answer is \"no OK\", an OnQueryClosePage error whose message no handler takes (trigger or event subscriber) is refused with their text.",
    tests: "An outside reporter's repro, issue 6924.",
    probe: "Corpus PR 3033, tests/al-language/pages/run-modal/LookupOkEditableAssigned.al (PLE Lookup OK Tests: 187 cells), green on the newest minor of each tested major; corpus PR 3050 (open) adds the other run routes, properties, LookupMode in OnOpenPage, the second run and, in LookupOkQueryCloseError.al, the close errors, measured on the 28 series.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr3033:"PLE Lookup OK Tests""#,
            r#"corpus-pr3050:"PLE Lookup OK Tests""#,
            r#"corpus-pr3050:"PLE Lookup Close Tests""#,
        ],
        since: "2026-12-29",
    },
}
