VariantOfOptionFieldCaption => {
    id: "variant-of-option-field-caption",
    assumed: "An Option field named directly (not one of its members) that a table of the same app declares itself, whose literal OptionCaption has one entry per member, differs from the members and fits its MaxLength, and that no table extension modifies, assigned to a variable of the routine's var section of type Variant, or handed to a by-value Variant parameter of a procedure without attributes of another codeunit called through a codeunit variable, carries the field's source captions (al-sema `lower/option_field_variant.rs`, al-builtins `conv/option_field_variant.rs`). Under language 1033, with no translation file of 1033 in the table's app, `Format` of the Variant in the measured forms gives what `Format` of the field gives: no length or length 0 with no format or format number 0, 1, 2 or 9, or with the format string `<Number>`, `<Number,5>`, `<Number,2>`, `<Text>` or `<Standard Format,2>`; length 5 or 1 with no format, format number 0 or `<Number>`. Under a language with a translation unit of the caption, `Format` of a Variant parameter with no length and no format or format number 0, 2 or 9 gives the unit's caption. A run marks this entry only where that `Format` gives another result (text, or error text and code) than the member names give. The assigned Variant with no length and no format or format number 0, 2 or 9 is pinned (LT DK Tests OptionFieldFormats) and marks nothing. Every `Variant.Is*` method, .NET marshalling and every other reader gets the Option with the member names; a copy into another Variant keeps the captions. Every other Format form, language, place and field keeps main's value",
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
