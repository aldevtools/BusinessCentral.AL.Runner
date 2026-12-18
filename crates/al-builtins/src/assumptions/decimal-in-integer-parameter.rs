DecimalInIntegerParameter => {
    id: "decimal-in-integer-parameter",
    assumed: "A Decimal, or a Variant that holds a Decimal, as the argument of an Integer parameter of a builtin converts at the parameter by its value, as a checked cast to Integer: a whole value converts, a fraction or a value past Int32 raises ConversionCast `Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value <value as written> to System.Int32.`, with no rounding. The expression form never decides, only the value does (a conditional with the quotient in an arm that is not taken, a sum, a sign, Abs, a division with `/`). Measured readers: the length and the number of Format (with a format string too, and for a Decimal field), the position and the length of CopyStr, RecordRef.Field, PadStr and List.Get; the same conversion is applied to the Integer parameter of every other builtin as the call boundary (al-sema `lower::call` `builtin_arg_slot`, `variant_integer_arg`; al-builtins `native::args::held_decimal_as_integer`). The text functions CopyStr, DelStr, InsStr, PadStr and SelectStr and the List methods keep their own reads of a Decimal (clean pins, `textfns::int_or_decimal`, `COL List Index Types`); a whole value past Int32 in a text function raises the same ConversionCast (`textfns::decimal_as_int`). A Variant that holds a BigInteger within Int32 converts too (`List.Get(V)`); a Variant that holds another kind reaches the builtin as it is (not measured). The converted length then runs the Format length rows these cells measure: an Integer in standard format 9 right-aligned in a longer positive length (`format::length::rest`), and a Decimal field with places in format 0 or 9 right-aligned in a positive length not shorter than its text, lengths 8 and 16 (`format::length::decimal_field_places`). Not served: `Format(x, 0, V)` with a Variant number does not compile on BC (AL0196, must-not-compile 5308); `RecordRef.Field(V)` is AL0196 on the oldest measured major's server only.",
    tests: "No Microsoft test. al-runner issue 10643 (review of pull request 10661, round 3).",
    probe: "Corpus pull request 2110, tests/al-language/types/operators-expressions/div-mod-result-type/: ArgDecFormat.al, ArgDecCopyStr.al, ArgDecOther.al (ten readers, eight Decimal states), ArgFormsFormat.al, ArgFormsCopyStr.al (nine expression forms), ArgVariantFormat.al, ArgVariantCopyStr.al, ArgVariantOther.al (six Variant states, nine readers), ArgVariantFld.al and ArgFld.al (Format of a Decimal field with four length carriers); must-not-compile case 5308. The same on every measured major (local runs; the RecordRef.Field(V) tests sit inside a version guard).",
    awaiting: Awaiting {
        issues: &[10643],
        cases: &[
            r#"corpus-pr2110:"LT DMR Arg Dec CopyStr""#,
            r#"corpus-pr2110:"LT DMR Arg Dec Format""#,
            r#"corpus-pr2110:"LT DMR Arg Dec Other""#,
            r#"corpus-pr2110:"LT DMR Arg Forms CopyStr""#,
            r#"corpus-pr2110:"LT DMR Arg Forms Format""#,
            r#"corpus-pr2110:"LT DMR Arg Variant CopyStr""#,
            r#"corpus-pr2110:"LT DMR Arg Variant Fld""#,
            r#"corpus-pr2110:"LT DMR Arg Variant Format""#,
            r#"corpus-pr2110:"LT DMR Arg Variant Other""#,
        ],
        since: "2026-12-17",
    },
}
