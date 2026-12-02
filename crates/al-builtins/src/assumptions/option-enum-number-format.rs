OptionEnumNumberFormat => {
    id: "option-enum-number-format",
    assumed: "`Format` of an Option or an Enum value (a field, a variable, a Variant holding one, a FieldRef value, an enum extension value) with the format code `<Number>` gives the ordinal, and `<Number,N>` gives the ordinal padded on the right with blanks to N characters and cut to N when it is longer (al-builtins `formatstr::option_number`); `Format(v, L, '<Number>')` with a positive length L gives the ordinal padded on the right to L and cut to L the same way (`formatstr::option_number_in_length`). A negative length with `<Number>`, and a length with `<Number,N>`, keep their refusal. Every other code on an Option or an Enum keeps its reading.",
    tests: "No Microsoft test found.",
    probe: "OptionEnumTextConversion.al Number_* (corpus PR 1861): `<Number>`, `<Number,5>`, `<Number,2>` and a length of 1 and 5 on an Option field, an Option variable, a Variant, a FieldRef value, an Enum variable and an enum extension value (82822), on the three majors of the corpus CI matrix.",
    awaiting: Awaiting {
        issues: &[10055],
        cases: &[
            r#"corpus-pr1861:"LT OT Format Tests"/Number_OptionField"#,
            r#"corpus-pr1861:"LT OT Format Tests"/Number_OptionBlankAndPlain"#,
            r#"corpus-pr1861:"LT OT Format Tests"/Number_OptionVariable"#,
            r#"corpus-pr1861:"LT OT Format Tests"/Number_OptionFieldRefValue"#,
            r#"corpus-pr1861:"LT OT Format Tests"/Number_EnumVariable"#,
            r#"corpus-pr1861:"LT OT Format Tests"/Number_EnumExtensionValue"#,
        ],
        since: "2026-12-02",
    },
}
