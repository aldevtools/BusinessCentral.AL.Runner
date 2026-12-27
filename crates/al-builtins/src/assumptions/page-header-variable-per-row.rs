PageHeaderVariablePerRow => {
    id: "page-header-variable-per-row",
    assumed: "On a Card or ListPlus page over a temporary record that code runs with Page.RunModal, with OnAfterGetRecord as its only row trigger, without parts and not a part, a control of the page's own layout outside the repeater whose source is a page variable of type Text shows, after TestPage.Next, TestPage.Previous and reads of a control, the value the variable held when OnAfterGetRecord ran for the row the page stands on. It shows the variable as it is now when page code or the test wrote it since the page read its rows.",
    tests: "No Microsoft test. al-runner issues 12167 and 11905.",
    probe: "Open corpus pull request 2703, tests/al-language/testpage/currpage-update-header-field/WrR3ShownCardRep.al and WrR3ShownLPlusRep.al, the cells with a Next or Previous step.",
    awaiting: Awaiting {
        issues: &[12167, 11905],
        cases: &[r#"corpus-pr2703:"LT WR3 S CardRep Tests""#, r#"corpus-pr2703:"LT WR3 S LPlusRep Tests""#],
        since: "2026-12-27",
    },
}
