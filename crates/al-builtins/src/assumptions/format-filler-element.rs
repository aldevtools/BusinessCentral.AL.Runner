FormatFillerElement => {
    id: "format-filler-element",
    assumed: "In a `Format` string, `<Filler Character,c>` pads the element right before it, to that element's width (al-builtins `formatstr::filler`). On a Decimal, an Integer and a BigInteger: `<Sign,N>`, `<Integer,N>` and `<Integer Thousand,N>` on the left, `<Decimals,N>` on the right of the digits the value has (Decimal only). An element without a width, literal text before the filler, and a filler at the start pad nothing; of two fillers in a row the last one counts; a `<Precision,..>` between is skipped; a number that does not fit keeps its stars. On a Date: `<Day,N>`, `<Month,N>` and `<Year4,N>` on the left, `<Month Text,N>` on the right, and nothing after `<Day>`. On a Time other than 0T: `<Hours24,N>` and `<Minutes,N>` on the left, and nothing after `<Hours24>`. On both, nothing after literal text behind a code. Only a text that differs from the pinned reading is marked. `<Decimals,N>` in a string with a `<Precision,..>`, and on a Decimal field with fewest places, keeps its zeros. Other elements of a Date or Time, two fillers in a row there, a text longer than its width there, a DateTime, 0T, and a string that also has a `<Comma,..>` keep their refusal.",
    tests: "Microsoft's Payment Export Mgt Unit Test, FixedWidthDecimalPrefixPlus (reported in al-runner issue 12860).",
    probe: "FormatFillerElement*.al (corpus PR 3231): the format strings on a Decimal (123.01, -123.4, 1234567), an Integer (123, -123, 0) and a BigInteger (123), and on a Date and a Time; measured on one local BC version. The comma string on the Integer -123, the Integer 0 and the BigInteger is not measured.",
    awaiting: Awaiting {
        issues: &[12860],
        cases: &[
            r#"corpus-pr3231:"FormatFillerElement DecPos""#,
            r#"corpus-pr3231:"FormatFillerElement DecNeg""#,
            r#"corpus-pr3231:"FormatFillerElement DecBig""#,
            r#"corpus-pr3231:"FormatFillerElement IntPos""#,
            r#"corpus-pr3231:"FormatFillerElement IntNeg""#,
            r#"corpus-pr3231:"FormatFillerElement IntZero""#,
            r#"corpus-pr3231:"FormatFillerElement BigInt""#,
            r#"corpus-pr3231:"FormatFillerElement DateTime""#,
        ],
        since: "2027-01-01",
    },
}
