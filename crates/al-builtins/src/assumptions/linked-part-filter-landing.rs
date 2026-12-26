LinkedPartFilterLanding => {
    id: "linked-part-filter-landing",
    assumed: "The test sets a filter on a ListPart linked by fields, on a ListPlus that runs modal as a lookup for edit. The part reads each row of its view once, from the first one: OnFindRecord gets '-' and OnNextRecord is not asked to step back. With two rows or more it stands on the first one and reads it as the test's next call on the page starts; the OK is the measured call, any other call, a close without one and an error in the handler read it too, so the count of reads stays the runner's earlier one there and is not measured. The ListPlus declares no trigger but OnInit, OnOpenPage, OnAfterGetRecord and OnAfterGetCurrRecord; the part has Editable = false and declares OnAfterGetRecord, or OnFindRecord and OnNextRecord, or all three, next to them OnInit and OnOpenPage, and no other trigger; it shows its rows ascending, in the primary key or in the key of its SubPageView; neither page has a page extension or an event subscriber. The test's calls on the page before are value reads, filters on a part and a SetValue of a control bound to a page variable. A part that is hidden while the test filters it is asked '-' too. Measured with no row, one row and two rows in the view. Not covered: a view that fills the runner's window, a move or an action before the filter, a part with OnAfterGetCurrRecord (runner issue 11574).",
    tests: "(none seen)",
    probe: r#"corpus-pr2906:"LT SFL Tests" (corpus PR 2906) and corpus-pr2922:"LT SLT P5850 Tests" (corpus PR 2922, for the page triggers and the closes): the trigger log of the test's filter on a part and of the OK after it, for a visible and a hidden part, on each major."#,
    awaiting: Awaiting {
        issues: &[12054],
        cases: &[r#"corpus-pr2906:"LT SFL Tests""#, r#"corpus-pr2922:"LT SLT P5850 Tests""#],
        since: "2026-12-26",
    },
}
