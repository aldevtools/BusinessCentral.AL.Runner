QuerySaveEndsOpenRows => {
    id: "query-save-ends-open-rows",
    assumed: "SaveAsXml, SaveAsCsv and SaveAsJson of a query variable that is open write the whole file and leave the variable without rows: the next Read returns false, or raises the metadata-changed error when OnBeforeOpen set a filter in that save, and a column has no row. Open runs the query again, also when rows were left before the save. A static save does not touch an open variable. A save that does not succeed keeps the rows: after an error of OnBeforeOpen, and after SaveAsCsv with format 0, the next Read goes on at the next row, and Open starts the query over (entry `query-reopen-rows-left`). SaveAsCsv with format 0 of an open variable writes nothing and does not run the trigger; it answers No when the result is used, else it raises the error 'Missing or invalid argument: Positions' (code QuerySaveAs). Two of these steps run without this id, as they did before it: the Read after a format 0 save with the result used, and Open, save, Open with no Read before the save. Not measured: format 0 with a dropped result on a variable that is not open or static, which is refused.",
    tests: "No Microsoft test: no save of an open query was found.",
    probe: "Corpus pull request 2777, codeunits \"Query Save While Open\" and \"Query Save That Fails\"; corpus pull request 2750, codeunit \"QRY Reopen Rows Left Tests\", its three SaveAs tests",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2777:"Query Save While Open""#, r#"corpus-pr2777:"Query Save That Fails""#, r#"corpus-pr2750:"QRY Reopen Rows Left Tests"/RowsLeft_SaveAsXmlThenOpen_ThenReadAll"#, r#"corpus-pr2750:"QRY Reopen Rows Left Tests"/RowsLeft_SaveAsJsonThenOpen_ThenReadAll"#, r#"corpus-pr2750:"QRY Reopen Rows Left Tests"/RowsLeft_SaveAsCsvThenOpen_ThenReadAll"#],
        since: "2026-12-25",
    },
}
