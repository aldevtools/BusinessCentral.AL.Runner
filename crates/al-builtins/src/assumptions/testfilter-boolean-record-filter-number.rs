TestFilterBooleanRecordFilterNumber => {
    id: "testfilter-boolean-record-filter-number",
    assumed: "TestPage.Filter.GetFilter of a Boolean field filtered to one value in filter group 0 of the page record, as the record handed to Page.Run leaves it, reads `1` for true and `0` for false, whether the record set it by SetRange, by SetFilter with `%1` or by SetFilter with the text `Yes`. Record.GetFilter of the same record still reads `Yes`. A group 0 filter that the page sets itself, in OnOpenPage, takes the same path and is not measured.",
    tests: "No corpus test. A local probe on a DE container of the newest supported major, 2026-12-04, with page Item Ledger Entries opened by Page.Run over a record filtered on Open and Positive: SetRange(Open, true) read `1`, SetRange(Positive, false) read `0`, SetFilter(Open, '%1', true) read `1`, SetFilter(Positive, 'Yes') read `1`, and the record's own GetFilter(Open) read `Yes`.",
    probe: "A corpus test of a Boolean filtered by the record handed to Page.Run and to Page.RunModal, true and false, typed and as text, on the three supported majors.",
}
