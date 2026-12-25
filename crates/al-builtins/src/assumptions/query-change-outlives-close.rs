QueryChangeOutlivesClose => {
    id: "query-change-outlives-close",
    assumed: "A SetRange, SetFilter or TopNumberOfRows on an open query, before or after its first Read, and a filter that OnBeforeOpen sets while a save of the open query runs, stay noted after Close: every later Read raises the metadata-changed error, also after a second Close, until Open runs the query with the new filters, an Open whose OnBeforeOpen raises (then Read returns false, also after a change before the first Read, and for an open query that was not read and not changed), or Clear empties the variable. After a change that follows a Read, the failed Open answers the same without this id (Change_Read_FailOpen, Change_Read_Close_FailOpen). A save whose OnBeforeOpen raises does not end an unread open query: Read gives the first row. A change before Open or after Close is not noted. A Read that raises this error leaves the variable without a row (measured after a save whose trigger set a filter and raised). Measured with the result of Read used; a dropped result raises the same error.",
    tests: "No Microsoft test: no Read after Close of a changed query was found.",
    probe: "Corpus pull request 2777, codeunits \"Query Change Then Close\", \"Query Save That Fails\" and \"Query Read After Failed Open\"",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2777:"Query Change Then Close""#, r#"corpus-pr2777:"Query Save That Fails""#, r#"corpus-pr2777:"Query Read After Failed Open""#],
        since: "2026-12-25",
    },
}
