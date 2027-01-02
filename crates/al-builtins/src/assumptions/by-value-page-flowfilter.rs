ByValuePageFlowFilter => {
    id: "by-value-page-flowfilter",
    assumed: "A record of an application table with a filter on a FlowFilter field, handed by value to the only parameter of a procedure without attributes of a ListPart page with SourceTableTemporary = true, called by name, gives the parameter the view of a fresh record (al-vm records/by_value_view/fresh_call.rs `flow_filtered_page_call`): no filters in any group, filter group 0, the primary key, ascending, with the caller's field values; the caller keeps its own view. The caller is a procedure of a Card page that reaches its part by CurrPage and hands the page's Rec or a plain local Record variable, that page's field OnValidate trigger handing its Rec the same way, or a method of a test codeunit whose one attribute is [Test], handing a plain local to a page variable; no caller with another attribute. The filters are on one or two FlowFilter fields and at most one other field, the whole primary key, in filter group 0; the record stands in group 0 on the primary key, ascending, with no field sorted descending, no marks, MarkedOnly off, no SetLoadFields, no SetAutoCalcFields and no ReadIsolation. Every read of the copy's view marks this entry. Every other shape keeps main's answer.",
    tests: "al-runner issue 13037: an outside app's item card hands its FlowFiltered Rec to a procedure of its ListPart from a local procedure its triggers call.",
    probe: "record/filters/ByValuePagePartProcedureView.al of corpus PR 3333 (merged, not pinned yet), codeunit \"REC BVPP Tests\": the nine `*_CopyIsFresh` cells, 58 of 58 in its CI run on every version it runs. Not measured: another caller or callee page type or object kind, FlowFilters with a filter in another group, a secondary key, descending order, marks, SetLoadFields or SetAutoCalcFields.",
    awaiting: Awaiting {
        issues: &[13037],
        cases: &[r#"corpus-pr3333:"REC BVPP Tests""#],
        since: "2027-01-02",
    },
}
