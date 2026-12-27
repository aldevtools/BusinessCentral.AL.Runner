PageHeaderVariablePerRow => {
    id: "page-header-variable-per-row",
    assumed: "On a Card or ListPlus page over a temporary record that code runs with Page.RunModal, without parts and not a part, whose only row trigger is its own OnAfterGetRecord (no page extension declares one), a control of the page's own layout outside the repeater whose source is a whole page variable of type Text shows, after TestPage.Next, TestPage.Previous and reads of a control's Value, Caption, Enabled, Editable or Visible, the value the variable held when OnAfterGetRecord ran for the row the page stands on. It shows the variable as it is now when the variable no longer holds what the last read row left in it, after any other test client call until the page reads its rows again, on a new blank line and off any row.",
    tests: "No Microsoft test. al-runner issues 12167 and 11905.",
    probe: "Open corpus pull request 2703, tests/al-language/testpage/currpage-update-header-field/WrR3ShownCardRep.al and WrR3ShownLPlusRep.al, the cells with a Next or Previous step.",
    awaiting: Awaiting {
        issues: &[12167, 11905],
        cases: &[r#"corpus-pr2703:"LT WR3 S CardRep Tests""#, r#"corpus-pr2703:"LT WR3 S LPlusRep Tests""#],
        since: "2026-12-27",
    },
}
