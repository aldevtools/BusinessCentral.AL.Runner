SetViewMalformedSpelling => {
    id: "set-view-malformed-spelling",
    assumed: "`Record.SetView` and `RecordRef.SetView`, on a table in the database or a temporary one, read a view by one rule. The parts VERSION, SORTING, ORDER and WHERE come once each in any order; another word, an empty VERSION, ORDER or name raises. WHERE is a list of any length of name, `=`, keyword and value; anything else raises, for a field of every type and class. A name is a number (never a field called so), a field name, a caption of the session language (measured in English, German, French, Danish, Spanish, Dutch and Belgian Dutch; the source or English caption where a field has none in it), the start of a field name, then the start of a caption, each the first declared one; a condition or SORTING on a name of no field is dropped. ORDER has one direction or one for each field of the first key that starts with the fields of SORTING (the primary key without one, the fields themselves where no key does); another number raises, and the record keeps its filters and direction with that key (where only the number of directions is wrong and the SORTING has a Blob, a Media field, a FlowField or a FlowFilter, or the view has a name or value no cell covers, the view reader alone reads the view: it raises and keeps the old key where the number also differs from the number of fields in SORTING, and raises nothing where it equals that number, which no cell measures). FILTER() keeps every row for every type, of two conditions on one field the last one counts, the value of CONST is the text itself, and the sentence of the error is in the session language. In another session language a caption or a name of no field keeps the view reader's answer.",
    tests: "No Microsoft test.",
    probe: "Corpus codeunits REC SetView Kinds Tests, one view per test on a table with every kind of field, and REC SetView Rule Tests, lists, names, seven session languages and values, and REC SetView Digits Tests, names that look like numbers and ORDER, each on a Record and a RecordRef of a table and of a temporary one: corpus PR 2834, corpus PR 2877 and corpus PR 2920. The older cells of corpus PR 1838 are in the pinned corpus.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr2834:"REC SetView Kinds Tests""#,
            r#"corpus-pr2877:"REC SetView Rule Tests""#,
            r#"corpus-pr2920:"REC SetView Digits Tests""#,
        ],
        since: "2026-12-25",
    },
}
