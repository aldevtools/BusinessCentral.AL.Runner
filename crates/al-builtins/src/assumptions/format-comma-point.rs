FormatCommaPoint => {
    id: "format-comma-point",
    assumed: "`Format(Value, 0, FormatString)` with a `<Comma,x>` element (al-builtins `formatstr::comma_point`): the text of the string without its `<Comma,..>` elements, with the decimal point that `<Decimals>` or `<Second dec.>` writes written as x; the last element wins and its place in the string does not matter; `<Comma>`, `<Comma,>` and `<Comma,..>` are the invalid-format error; the language does not change the text. Runs only for the rows of `comma_point::CELLS`: each by value type (Decimal, Integer, BigInteger, Date that is no closing date, Time, DateTime), the exact format string and the languages it was measured under (1033; some rows also 1031 and 1036), Length 0, a value without field places, no report format region, and no negative Decimal that `<Precision,A:B>` rounds to zero. Every other string, type, language, length or value keeps main's path.",
    tests: "No Microsoft test. Outside reports: `Format(DateTime, 0, '<Year4>-<Month,2>-<Day,2>T<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2><Second dec.><Comma,.>Z')` refused (al-runner issue 10006); `Format(Decimal, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.>')` refused (al-runner issue 10007).",
    probe: "Corpus PR 1842 (open), format-evaluate/format-comma/ (FormatCommaDecimal.al, FormatCommaInteger.al, FormatCommaDateTime.al, FormatCommaDateTimeValue.al, FormatCommaLanguage.al; codeunits 74380-74384): 138 tests, the same values on BC 27.5, 28.5 and 29.0.",
    awaiting: Awaiting {
        issues: &[10006, 10007],
        cases: &[
            r#"corpus-pr1842:"FC Comma Decimal""#,
            r#"corpus-pr1842:"FC Comma Integer""#,
            r#"corpus-pr1842:"FC Comma Date And Time""#,
            r#"corpus-pr1842:"FC Comma DateTime""#,
            r#"corpus-pr1842:"FC Comma Language""#,
        ],
        since: "2026-12-02",
    },
}
