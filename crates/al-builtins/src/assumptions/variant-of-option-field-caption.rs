VariantOfOptionFieldCaption => {
    id: "variant-of-option-field-caption",
    assumed: "An Option field named directly (not one of its members) of a table of an app, with no OptionCaptionML and an OptionCaption, if any, that fits its MaxLength, assigned to a variable of the routine's var section of type Variant, or handed to a by-value Variant parameter of a procedure without attributes (of another codeunit called through a codeunit variable, or a local procedure of the same object), carries its field into the Variant (al-sema `lower/option_field_variant.rs`, al-builtins `conv/option_field_variant.rs`). `Format` of the Variant gives the captions in force (entry `translated-option-fieldref-value-text`): under language 1033 with no length or length 0 with no format or format number 0, 1, 2 or 9, or with the format string `<Number>`, `<Number,5>`, `<Number,2>`, `<Text>` or `<Standard Format,2>`, and length 5 or 1 with no format, format number 0 or `<Number>`; under another language with no length and no format or format number 0, 2 or 9. A run marks this entry only where that `Format` gives another result (text, or error text and code) than the member names give, except the assigned Variant in the pinned form (LT DK Tests OptionFieldFormats). Every `Variant.Is*` method, .NET marshalling and every other reader gets the Option with the member names; a copy into another Variant keeps the captions. Every other Format form, language, place and field keeps main's value. Measured on the 28 series, minor 5, and by corpus PR 1861; the 27 and 29 series are not measured for the shapes corpus PR 1861 does not hold",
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
