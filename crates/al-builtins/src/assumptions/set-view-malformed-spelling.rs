SetViewMalformedSpelling => {
    id: "set-view-malformed-spelling",
    assumed: "`Record.SetView` on a table in the database reads the malformed views the corpus pins the same way for the other names, fields, values and blanks: fields of every type, a FlowField, a FlowFilter, a field of a table extension, a system field, a name with a parenthesis; a name of no field with any characters; a value 0 or 1 without a keyword; several SORTING fields before an empty WHERE; blanks beside a parenthesis, a comma or `=`; NFILTER, `)WHERE` and `=FILTER`; two conditions of which the first is the start of the name of the field the second names. One condition, or two of which one is dropped.",
    tests: "No Microsoft test.",
    probe: "Corpus codeunit REC SetView Kinds Tests: one view per test on a table with every kind of field.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2834:"REC SetView Kinds Tests""#],
        since: "2026-12-25",
    },
}
