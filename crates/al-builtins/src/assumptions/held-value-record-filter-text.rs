HeldValueRecordFilterText => {
    id: "held-value-record-filter-text",
    assumed: "Record.SetRange, and Record.SetFilter with exactly one value and the filter %1 or a text without a placeholder followed by |%1, of a Text or Code field take an enum value held by a Variant or read with FieldRef.Value as its caption in the language in force, the ordinal where the caption is empty, and the same calls take such an Option value of a field with an OptionCaption as its caption. Entry `translated-option-fieldref-value-text` alone covers a SetRange of an enum value whose caption is neither empty nor the member name, and an Option value whose caption differs from the member name. Not served here: an enum caption the runner does not resolve from the translation files of its app, FieldRef as the target, another filter text, more values, another type of field",
    tests: "No Microsoft test found.",
    probe: "EnumValueIntoFilter.al VariantEnum_IntoText, FieldRefEnum_IntoCode, VariantOption_IntoText, EmptyCaption_FilterIsOrdinal and the German forms (corpus PR 3166, content ce1fa2c355), measured on the 28 series.",
    awaiting: Awaiting {
        issues: &[12762],
        cases: &[r#"corpus-pr3166:"LT EFV Tests""#],
        since: "2026-12-31",
    },
}
