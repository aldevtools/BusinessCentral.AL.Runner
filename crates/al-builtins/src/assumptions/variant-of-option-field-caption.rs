VariantOfOptionFieldCaption => {
    id: "variant-of-option-field-caption",
    assumed: "An Option field named directly (not one of its members) of a table of an app, with no OptionCaptionML and an OptionCaption, if any, that fits its MaxLength, assigned to a variable of the routine's var section of type Variant, or handed to a by-value Variant parameter of a procedure without attributes (of another codeunit called through a codeunit variable, or a local procedure of the same object), carries its field into the Variant (al-sema `lower/option_field_variant.rs`, al-builtins `conv/option_field_variant.rs`). `Format` of the Variant gives the captions in force (entry `translated-option-fieldref-value-text`): under language 1033 with no length or length 0 with no format or format number 0, 1, 2 or 9, or with the format string `<Number>`, `<Number,5>`, `<Number,2>`, `<Text>` or `<Standard Format,2>`, and length 5 or 1 with no format, format number 0 or `<Number>`; under another language with no length and no format or format number 0, 2 or 9. The assigned Variant is pinned in every one of these forms, and the parameter of another codeunit under language 1033 with no length and no format or format number 0, 1, 2 or 9; a run marks this entry only in the other cells, and only where that `Format` gives another result (text, or error text and code) than the member names give. Every `Variant.Is*` method, .NET marshalling and every other reader gets the Option with the member names; a copy into another Variant keeps the captions. Every other Format form, language, place and field keeps main's value.",
    tests: "No Microsoft test found.",
    probe: "OptionEnumTextConversion.al VariantOfOptionField_Places_Language1033, 1030 and 1031: the field assigned, handed to a local procedure and to another codeunit, in fifteen Format forms, on Option fields with and without OptionCaption and without a blank first member; measured on two local BC versions (corpus PR 2879).",
    awaiting: Awaiting {
        issues: &[10054],
        cases: &[
            r#"corpus-pr2879:"LT OT Format Tests"/VariantOfOptionField_Places_Language1033"#,
            r#"corpus-pr2879:"LT OT Format Tests"/VariantOfOptionField_Places_Language1030"#,
            r#"corpus-pr2879:"LT OT Format Tests"/VariantOfOptionField_Places_Language1031"#,
        ],
        since: "2026-12-26",
    },
}
