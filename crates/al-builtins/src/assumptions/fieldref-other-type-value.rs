FieldRefOtherTypeValue => {
    id: "fieldref-other-type-value",
    assumed: "Under GlobalLanguage 1033, a value of another type than the field's, given to `FieldRef.Value`, `FieldRef.Validate`, `FieldRef.SetRange` or `FieldRef.SetFilter`, typed or in a Variant, or in a Variant to `Record.Validate`, `Record.SetRange` or `Record.SetFilter`, converts by one table of the value's type and the field's type (al-builtins `fieldref_convert`): the same value or error for every call. Filters: SetRange with one or two values, SetFilter with one or two values and a filter text of %1 and %2 with comparison signs, `..`, `|` and `&`, where the first value that does not convert raises. The state of the record changes no cell: new, stored, temporary, from GetTable, filter groups -1, 1, 2 and 6 (Record.SetFilter in group 6 is refused), a key field, a FieldRef of a KeyRef, a FlowField, a FlowFilter, a field of a table extension. A text into a Guid field raises when it is held in a Variant and is read as a Guid otherwise. The oldest supported major raises other texts for the same cells (al-version `FieldRefTextNumberEvaluateErrorFrom28`). Cells the corpus pins for these calls run clean (`fieldref_convert::pinned`).",
    tests: "No Microsoft test found. The refused corpus files FieldRefConvertRefused.al, FvcOptionMemberVariantIntoDate.al, FvcTemporalIntoNumberPlaces.al and FvcIntegerIntoDateAssertError.al in recordref-fieldref (pinned) pass through it.",
    probe: "Corpus pull request 2885 (open), https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2885: codeunits REC FRef Convert Number Tests, REC FRef Convert Kind Tests, REC FRef Convert Text Tests and REC FRef Convert Call Tests in tests/al-language/recordref-fieldref/fieldref-value-convert, measured on a local BC of the oldest and the middle supported major. Refused, not measured: three or more values, another filter text, a typed value of another type in Record.SetRange or Record.SetFilter, a decimal text of more than 15 digits or with odd separators, 000000T into a Date or DateTime field, a system field, another language.",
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
