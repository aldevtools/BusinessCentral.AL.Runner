PartNoRowSelectionIntoCopy => {
    id: "part-no-row-selection-into-copy",
    assumed: "CurrPage.SetSelectionFilter(Sel) in a procedure of a ListPart that stands on no row, called after its ListPlus host, which ran modal, closed; Sel is a copy of the part's Rec (Sel.Copy(Rec)): the same filters, no marks, MarkedOnly off, not temporary. The part has a stored source table and a SubPageLink of field entries only. Sel ends with one filter for each primary key field and no other: the value the SubPageLink sets, the value a filter set through the TestPage sets, else the blank value of the field; a link field that is not in the primary key gets no filter. Its count is 0. The part stands on no row because it was hidden, because its OnFindRecord answered false, or because a filter of the test leaves no row. The host closed with LookupOK through OK().Invoke(); the test's calls on the page before it are value reads, filters on a part and a SetValue of a control bound to a page variable. No part of the host declares OnAfterGetCurrRecord: there the values are measured too, but the triggers the runner runs around them differ (runner issue 11574). A filter of the test on a part that declares OnFindRecord landed as in linked-part-filter-landing. Not covered: a host that is still open, a host of another page type, a part without a link and a record with other filters than Rec.",
    tests: "(none seen)",
    probe: r#"corpus-pr2906:"LT SFL Tests" (corpus PR 2906): the filters and the count of the record after SetSelectionFilter of a part on no row, for a link inside and outside the primary key, with and without a filter of the test, on each major."#,
    awaiting: Awaiting {
        issues: &[12054],
        cases: &[r#"corpus-pr2906:"LT SFL Tests""#],
        since: "2026-12-26",
    },
}
