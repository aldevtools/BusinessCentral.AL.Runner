JsonDoubleAsDecimal => {
    id: "json-double-as-decimal",
    assumed: "`JsonValue.AsDecimal`, `JsonObject.GetDecimal` and `JsonArray.GetDecimal` of a number with a fraction or an exponent that `ReadFrom` (Text or InStream) or `NavApp.GetResourceAsJson` read (al-builtins `json/double.rs`): BC holds the number as a double and gives 15 digits of it. The double is scaled to 15 digits in double arithmetic, in two steps where the first leaves 14, and rounded, a tie to the even digit; the scale is at most 28. A number beyond the range of a .NET decimal raises the conversion error to Decimal18. The corpus reads four such numbers from a Text (0.30000000000000004, 0.12345678901111111, 4611686018427387905.5 and the error of 1e40), which does not measure the rule; the entry marks every number AsDecimal changes, every exponent form (below 0.0001, and from 1e17), -0.0, and every error, by every route. A number of at most 15 digits in no exponent form is main's answer and carries no mark.",
    tests: "No Microsoft test. al-runner issue 10608, first item.",
    probe: "Corpus PR 2685 (open), codeunit 72502 \"LT JsT Value Getters\", its seven tests on AsDecimal of a number of more than 15 digits, of an exponent number and by every route; measured on a local BC, version in the pull request.",
    awaiting: Awaiting {
        issues: &[10608],
        cases: &[
            r#"corpus-pr2685:"LT JsT Value Getters"/JsonValue_AsDecimal_NumberOf16Digits_RoundsTheScaledDouble"#,
            r#"corpus-pr2685:"LT JsT Value Getters"/JsonValue_AsDecimal_NumberOver15Digits_KeepsFifteen"#,
            r#"corpus-pr2685:"LT JsT Value Getters"/JsonValue_AsDecimal_ExponentNumber_KeepsFifteenDigits"#,
            r#"corpus-pr2685:"LT JsT Value Getters"/JsonValue_AsDecimal_ExponentNumberAboveTheRange_RangeErrorThenConversionError"#,
            r#"corpus-pr2685:"LT JsT Value Getters"/Json_GetDecimal_NumberOver15Digits_SameByEveryRoute"#,
            r#"corpus-pr2685:"LT JsT Value Getters"/JsonValue_AsDecimal_BelowTheEighteenthDecimal_KeepsWhatFormatRounds"#,
            r#"corpus-pr2685:"LT JsT Value Getters"/NavApp_GetResourceAsJson_GetDecimalOver15Digits_SameAsReadFrom"#,
        ],
        since: "2026-12-24",
    },
}
