FieldRefOtherTypeValue => {
    id: "fieldref-other-type-value",
    assumed: "Under GlobalLanguage 1033, a value of another type than the field's, given to `FieldRef.Value`, `FieldRef.Validate`, `FieldRef.SetRange` or `FieldRef.SetFilter`, typed or in a Variant, or in a Variant to `Record.Validate`, `Record.SetRange` or `Record.SetFilter`, converts by one table of the value's type and the field's type (al-builtins `fieldref_convert`): the same value or error for every call; what the call does after the conversion is its own. Filters: SetRange with one or two values, SetFilter with one or two values and a filter text of %1 and %2 with comparison signs, `..`, `|` and `&`, where the first value that does not convert raises. The state of the record changes no cell: new, stored, temporary, from GetTable, filter groups -1, 1, 2 and 6 (Record.SetFilter in group 6 is refused), a key field, a FieldRef of a KeyRef, a FlowField, a FlowFilter, a field of a table extension. A text into a Guid field raises when it is held in a Variant and is read as a Guid otherwise. The oldest supported major raises other texts for the same cells (al-version `FieldRefTextNumberEvaluateErrorFrom28`). Cells the corpus pins for these calls run clean (`fieldref_convert::pinned`), and so does a cell whose answer is the one the call gave before the table.",
    tests: "No Microsoft test found. The refused corpus files FieldRefConvertRefused.al, FvcOptionMemberVariantIntoDate.al, FvcTemporalIntoNumberPlaces.al and FvcIntegerIntoDateAssertError.al in recordref-fieldref (pinned) pass through it. The Integers 0, 1 and 31 into a Date field, in the record states and key layouts the deleted entry fieldref-value-integer-into-date held apart, are cells of corpus PR 1629, corpus PR 1979, corpus PR 1984, corpus PR 2021, corpus PR 2084, corpus PR 2219, corpus PR 2220, corpus PR 2259, corpus PR 2273, corpus PR 2276, corpus PR 2321 and corpus PR 2569 (pinned, or with the next corpus bump).",
    probe: "Corpus pull request 2885 (merged, not in the pinned corpus), https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2885: codeunits REC FRef Convert Number Tests, REC FRef Convert Kind Tests, REC FRef Convert Text Tests and REC FRef Convert Call Tests in tests/al-language/recordref-fieldref/fieldref-value-convert, measured on a local BC of the oldest and the middle supported major. Not measured, and so with the answer (a value, an error or a refusal) the call had before the table: a DateFormula and a RecordId, three or more values, another filter text, a typed value of another type in Record.SetRange or Record.SetFilter, a decimal text of more than 15 digits or with odd separators, 000000T into a Date or DateTime field, a system field, another language.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr2885:"REC FRef Convert Number Tests""#,
            r#"corpus-pr2885:"REC FRef Convert Kind Tests""#,
            r#"corpus-pr2885:"REC FRef Convert Text Tests""#,
            r#"corpus-pr2885:"REC FRef Convert Call Tests""#,
        ],
        since: "2026-12-26",
    },
}
