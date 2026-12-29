LookupOkOpenEditableAssigned => {
    id: "lookup-ok-open-editable-assigned",
    assumed: "OK of a lookup page that shows no row, on a Worksheet, Card, Document, ListPlus or no-PageType page with a source table, a repeater of its own (no property but ShowCaption or Visible), not Editable = false, not InsertAllowed = false and no page extension, without OnFindRecord, run by a Page variable in lookup mode or by Page.RunModal(Id, Rec) with its return value used over a table that is not temporary, whose OnInit (once at most) or OnOpenPage assigns CurrPage.Editable: OK is there unless the value before OnOpenPage (Page.Editable(..) of the variable, else the OnInit value, else true) or the last assignment in OnOpenPage is false. DeleteAllowed = false and Page.Editable(true) on the variable only on a Worksheet, not both. A later assignment, a LookupMode call that follows an assignment while the page opens, Page.RunModal(0, Rec), a TableRelation lookup and every other shape keep the earlier rules. Where those refuse and this answers OK, an OnQueryClosePage error whose message no handler takes is refused with their text.",
    tests: "An outside reporter's repro, issue 6924.",
    probe: "Corpus PR 3033, tests/al-language/pages/run-modal/LookupOkEditableAssigned.al (PLE Lookup OK Tests: 187 cells), green on the newest minor of each tested major.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr3033:"PLE Lookup OK Tests""#],
        since: "2026-12-29",
    },
}
