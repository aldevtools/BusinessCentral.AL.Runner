DrillDownPageRowsAndMode => {
    id: "drill-down-page-rows-and-mode",
    assumed: "TestField.DrillDown() on a control without an OnDrillDown trigger (al-vm pages/drill_down.rs). A FlowField opens the control's DrillDownPageId, else the one of its CalcFormula's table; with neither it raises that the method is not supported, also where the table has a LookupPageId. The formula's conditions are filters in group 0 of the page's Rec: a const, a filter, the value of a stored field, a set flow filter, its upper limit and a field(filter()) text; an unset flow filter and a blank text add none. The page's own SourceTableView stays in group 2. A field with a stored value opens the control's page on every row where each control over that field names a page. Over more than one row, and always for a FlowField, a List, a ListPlus and a Card open for view and a Worksheet for edit.",
    tests: "No Microsoft test is counted here.",
    probe: "TODO corpus probe pull request (cells of tests/neighbors/drilldown-page-open, measured on the 28 series, minor 5).",
}
