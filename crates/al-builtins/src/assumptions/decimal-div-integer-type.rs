DecimalDivIntegerType => {
    id: "decimal-div-integer-type",
    assumed: "`V := Dec div 1` holds a Decimal in the Variant (IsDecimal true, IsInteger false, Format `1`), as BC 27.5, 28.5 and 29.0 agree: V a local Variant of the routine's var section, Dec a local Decimal variable, the divisor an Integer literal, the value assigned with `:=`. The quotient is the truncated whole number, the value main already computes, now of type Decimal. Every other operand pair of `div` (Decimal div Decimal, Integer div Decimal, a Byte or BigInteger operand, a field or a global as the left side, a call or an expression as an operand), every other sink (a Variant parameter, an array, a field, `exit`) and `mod` keep main's result, not pinned.",
    tests: "No Microsoft test. al-runner issue 10643 (SShadowS's repro and measurement).",
    probe: "Open corpus pull request 2099, tests/al-language/recordref-fieldref/fieldref-value-convert/FvcVariantIntegerSourcesIntoDate2.al `Variant_DecimalDiv` (CI run 48511532335: flags `Decimal,`, Format and Format(V, 0, 9) `1`, the same on BC 27.5, 28.5 and 29.0).",
    awaiting: Awaiting {
        issues: &[10643],
        cases: &[r#"corpus-pr2099:"LT VIS2 Integer Tests"/Variant_DecimalDiv"#],
        since: "2026-12-10",
    },
}
