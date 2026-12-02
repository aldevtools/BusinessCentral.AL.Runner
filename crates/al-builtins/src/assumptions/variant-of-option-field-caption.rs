VariantOfOptionFieldCaption => {
    id: "variant-of-option-field-caption",
    assumed: "An Option field of a table named directly (not one of its members), whose literal OptionCaption has one entry per member and differs from the members, assigned to a Variant or handed to a by-value Variant parameter, carries the field's captions as `Format` of the field shows them (al-sema `lower/option_field_variant.rs`, al-builtins `conv/option_field_variant.rs`): `Format` of the Variant in formats 0 and 1 and with `<Text>` or a length gives the caption, a blank caption a blank, formats 2 and 9 and `<Number>` the ordinal. A run marks this entry only where that `Format` gives another result than the member names give. The kind tests (IsOption, IsInteger) read the Option it holds, a copy into another Variant keeps the captions, and every other reader gets the Option with the member names, as before. A field without OptionCaption, with OptionCaptionML, with captions equal to the members and a member named through the field keep main's value.",
    tests: "No Microsoft test found.",
    probe: "OptionEnumTextConversion.al VariantOfOptionField_Closed, VariantOfOptionField_BlankFirstMember, VariantOfOptionField_NoOptionCaption, Number_OptionField (corpus PR 1861): the Variant assigned and as a Variant parameter, formats 0, 1, 2, 9, `<Number>`, `<Text>`, a length, IsOption and IsInteger, on the three majors of the corpus CI matrix.",
    awaiting: Awaiting {
        issues: &[10054],
        cases: &[
            r#"corpus-pr1861:"LT OT Format Tests"/VariantOfOptionField_Closed"#,
            r#"corpus-pr1861:"LT OT Format Tests"/VariantOfOptionField_BlankFirstMember"#,
            r#"corpus-pr1861:"LT OT Format Tests"/Number_OptionField"#,
        ],
        since: "2026-12-02",
    },
}
