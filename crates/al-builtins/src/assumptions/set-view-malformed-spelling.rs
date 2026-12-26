SetViewMalformedSpelling => {
    id: "set-view-malformed-spelling",
    assumed: "`Record.SetView` and `RecordRef.SetView`, on a table in the database or a temporary one, read a view by one rule. The parts VERSION, SORTING, ORDER and WHERE come once each in any order; another word, an empty VERSION, ORDER or name raises. WHERE is a list of any length of name, `=`, keyword and value; anything else raises, for a field of every type and class. A name is a field name, a number, a caption of the session language (English or German), the start of a field name, then the start of a caption, each the first declared one; a condition or SORTING on a name of no field is dropped. FILTER() keeps every row for every type, of two conditions on one field the last one counts, the value of CONST is the text itself, and the sentence of the error is German in a German session.",
    tests: "No Microsoft test.",
    probe: "Corpus codeunits REC SetView Kinds Tests, one view per test on a table with every kind of field, and REC SetView Rule Tests, lists, names, languages and values on a Record and a RecordRef of a table and of a temporary one.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr2834:"REC SetView Kinds Tests""#,
            r#"corpus-pr2877:"REC SetView Rule Tests""#,
        ],
        since: "2026-12-25",
    },
}
