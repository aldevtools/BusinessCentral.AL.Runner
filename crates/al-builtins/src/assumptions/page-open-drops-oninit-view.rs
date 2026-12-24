PageOpenDropsOninitView => {
    id: "page-open-drops-oninit-view",
    assumed: "When the open itself brings the view (a TestPage open with OpenEdit, OpenView or OpenNew, its parts included; the static Page.Run(Id, Rec), caught by a Trap or answered by a PageHandler; Page.RunModal(Id, Rec) with a ModalPageHandler, its result used or not), what the page's OnInit wrote to Rec's filters in group 0, its current key and its direction is gone when OnOpenPage starts, whatever filter group OnInit ends in; the handed record's filters, key and direction stay. Group 2 filters, marks, MarkedOnly and the position stay. After a handed record the current filter group is 0 when OnOpenPage starts; after a TestPage open it is the one OnInit ended in. Page.Run(Id) and Page.RunModal(Id) keep everything.",
    tests: "No Microsoft test: al-runner issues 11270 and 6924.",
    probe: "Corpus PR 2568, folder tests/al-language/testpage/currpage-update-header-field.",
    awaiting: Awaiting {
        issues: &[11270, 6924],
        cases: &[r#"corpus-pr2568:"LT SQF Init Filter Tests""#, r#"corpus-pr2568:"LT SQG Init Filter Tests""#, r#"corpus-pr2568:"LT SQH Init View Tests""#, r#"corpus-pr2568:"LT SQI Init Route Tests""#],
        since: "2026-12-24",
    },
}
