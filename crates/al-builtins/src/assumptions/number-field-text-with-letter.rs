NumberFieldTextWithLetter => {
    id: "number-field-text-with-letter",
    assumed: "In an en-US session a Text or Code of printable ASCII characters with at least one letter, given as the first value to an Integer, BigInteger or Decimal field, raises 'The value \"<text>\" can't be evaluated into type <type>.' (Evaluate:Format; before Business Central 28 'The type Nav<type> is unknown.', NotSupportedType), and the field keeps the filter it had. The calls: FieldRef.SetRange with one or two values, FieldRef.SetFilter with one value and the filter text %1, <>%1, >%1, <%1, >=%1, <=%1, %1.. or ..%1, FieldRef.SetFilter with two values and %1|%2, %1..%2 or <>%1&<>%2, and Record.SetRange and Record.SetFilter in the same forms with Variants. How the value is written does not matter (variable, parameter, literal, Label, field, array element, function result, Variant, FieldRef.Value()), nor what the second value is, nor the field or table (stored, FlowField, FlowFilter, key field, extension field, temporary, KeyRef.FieldIndex), in every filter group but 6. The six texts AB00000000, A1, 1A, ABC, XY and ABCDEFGHI held by a parameter are pinned in the nine calls of corpus:\"LT FTN Typed Tests\" and corpus:\"LT FTN Variant Tests\"; the runner does not know how a value was written, so these calls run through this entry too.",
    tests: "corpus:\"LT FTN Typed Tests\" and corpus:\"LT FTN Variant Tests\" (pinned, every supported major) for the six texts. The other texts, calls, sources and states: the open probe, codeunit LT FTL Text Letter Tests.",
    probe: "Pin the open probe with the next corpus bump. Refused, not measured: a session or report in another language, filter group 6 (Record.SetFilter raises nothing there), another filter text, three or more values, a text with a letter as the second value after a first value that converts, a text with a character that is not printable ASCII, and texts without a letter that are no number (signs, blanks, separators).",
    awaiting: Awaiting {
        issues: &[9263],
        cases: &[r#"no-open-probe:FieldRefFilterTextWithLetter"#],
        since: "2026-12-26",
    },
}
