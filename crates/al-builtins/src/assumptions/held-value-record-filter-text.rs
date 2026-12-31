HeldValueRecordFilterText => {
    id: "held-value-record-filter-text",
    assumed: "Record.SetRange, and Record.SetFilter with one value and the filter %1 or a text without a placeholder followed by |%1, or with two values and the filter %1..%2 (Text or Code field) or %1|%2 (Text field), of a Text or Code field take an enum value or an Option value of a field held by a Variant or read with FieldRef.Value as its caption in the language in force, each value converted on its own, a text beside it as typed. An empty enum caption gives the ordinal. An Option whose OptionCaption is missing or has no entry or an empty one for the member gives the member name. An ordinal without a member gives the number, also where OptionCaption has an entry at that place. A typed enum or Option value does not compile as such a value (AL0193). Entry `translated-option-fieldref-value-text` alone covers a SetRange of an enum value whose caption is neither empty nor the member name, and an Option value whose caption differs from the member name. Not served here: an Option variable held by a Variant, a Variant in which a procedure returned an Option field, an enum caption the runner does not resolve from the translation files of its app, FieldRef as the target, another filter text, more values, another type of field",
    tests: "No Microsoft test found.",
    probe: "EnumValueIntoFilter.al VariantEnum_IntoText, FieldRefEnum_IntoCode, VariantOption_IntoText, EmptyCaption_FilterIsOrdinal and the German forms (corpus PR 3166, content ce1fa2c355); the ordinal without a member, the caption gaps, the two-value and the from-to forms in corpus PR 3184; measured on the 28 series.",
    awaiting: Awaiting {
        issues: &[12762],
        cases: &[r#"corpus-pr3166:"LT EFV Tests""#, r#"corpus-pr3184:"LT EFV Form Tests""#],
        since: "2026-12-31",
    },
}
