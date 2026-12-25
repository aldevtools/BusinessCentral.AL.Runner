PageOpenDropsOninitView => {
    id: "page-open-drops-oninit-view",
    assumed: "When the open itself brings the view (a TestPage open with OpenEdit, OpenView or OpenNew, its parts included; the static Page.Run(Id, Rec), caught by a Trap or answered by a PageHandler; Page.RunModal(Id, Rec) with a ModalPageHandler, its result used or not), what the page's OnInit wrote to Rec's view is gone when OnOpenPage starts. After a handed record (the three static routes) the page has that record's filters of every filter group, its marks, MarkedOnly, current key and direction, and the current filter group is 0. A temporary handed record is the same. Nothing OnInit wrote counts as a filter write there, an identical SetRange, a SetRange another field cleared, a FilterGroup round trip and a Reset among them, so GetFilter reads the handed filters as after an OnInit without a write; the same holds for a record handed without filters. After a TestPage open only the filters in group 0, the current key and the direction are dropped, whatever filter group OnInit ends in; group 2 filters, marks, MarkedOnly and the current filter group stay as OnInit left them. The position is not part of this: after a handed record, a MarkedOnly record or an OnInit that moves Rec (Rec.Get) still gives one more OnAfterGetCurrRecord call than BC. Page.Run(Id) and Page.RunModal(Id) keep everything.",
    tests: "No Microsoft test: al-runner issues 11270 and 6924.",
    probe: "Corpus PR 2568, folder tests/al-language/testpage/currpage-update-header-field.",
    awaiting: Awaiting {
        issues: &[11270, 6924],
        cases: &[r#"corpus-pr2568:"LT SQF Init Filter Tests""#, r#"corpus-pr2568:"LT SQG Init Filter Tests""#, r#"corpus-pr2568:"LT SQH Init View Tests""#, r#"corpus-pr2568:"LT SQI Init Route Tests""#, r#"corpus-pr2568:"LT SQJ Handed View Tests""#, r#"corpus-pr2568:"LT SQJ Tmp Tests""#, r#"corpus-pr2568:"LT SQW Rewrite Tests""#],
        since: "2026-12-24",
    },
}
