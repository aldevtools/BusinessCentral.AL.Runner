OptionEnumNumberFormat => {
    id: "option-enum-number-format",
    assumed: "`Format` of an Option or an Enum value with `<Number>` or `<Number,N>` follows the pinned rule of a member's ordinal (corpus:\"LT OT Format Tests\"/Number_OptionField: padded on the right to N, cut to N) also on a negative ordinal, whose sign counts as a character, on another ordinal that names no member, on a platform option such as Action or FieldClass, on an Option whose members are those of an Option field of a system table, and beside other text or a second `<Number>` code, where each part is written in turn (al-builtins `formatstr::option_number`). A negative length with `<Number>`, and a length with `<Number,N>`, keep their refusal. Every other code on an Option or an Enum keeps its reading.",
    tests: "No Microsoft test found.",
    probe: "OptionEnumTextConversion.al Number_EveryString_* and Number_NegativeOption_FieldRefValue: ten format strings and seven lengths on an Option field, an Option variable, a FieldRef value and an Enum, ordinals 2, 1, -1 and -12345; measured on two local BC versions (corpus PR 2879). It holds no ordinal past the last member and no platform option: those two shapes stay without a cell.",
    awaiting: Awaiting {
        issues: &[10055],
        cases: &[
            r#"corpus-pr2879:"LT OT Format Tests"/Number_EveryString_Option"#,
            r#"corpus-pr2879:"LT OT Format Tests"/Number_EveryString_NegativeOption"#,
            r#"corpus-pr2879:"LT OT Format Tests"/Number_EveryString_Enum"#,
            r#"corpus-pr2879:"LT OT Format Tests"/Number_NegativeOption_FieldRefValue"#,
        ],
        since: "2026-12-26",
    },
}
