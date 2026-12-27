FormatCommaElement => {
    id: "format-comma-element",
    assumed: "Format(Value, 0, FormatString) of a Decimal, an Integer, a BigInteger, a Duration, a Date that is no closing date, a Time, a DateTime, a Text or a Boolean, without the DecimalPlaces of a field, where the string has <Comma,x> elements. The element takes exactly one character x that is not < or >; <Comma>, <Comma,> and two characters are the invalid-format error. It writes nothing. Directly after <Decimals>, <Decimals,N>, <Standard Format,N> of a Decimal with N 0, 1, 2 or 9, or <Second dec.> at the end of the string, it is the decimal point of what that code writes, and the last of several wins. Anywhere else (before the decimals, after a literal, after <Standard Format,3> or 4) it changes nothing. It does not change which codes a type takes: a number code (<Sign>, <Integer>, <Integer Thousand>, <Decimals>) on a value that is no number is the invalid-format error, and so is <Sign><Integer Thousand><Decimals> without an element on a Date, a Time or a DateTime. <Precision,0:1>, <Precision,1:4> and <Precision,2:3> in front round the Decimal as the other pairs do. <Sign><Integer Thousand><1000Character,x><Decimals> with an element, and the same string with <1000Character,.> without one, group the digits with the named character when that code comes directly after <Integer Thousand>; elsewhere it changes nothing. Outside this entry, unmarked: the strings and values of comma_point::CELLS and PINNED_END, one element beside <Sign>, one integer code and one decimals code on a number (separators), and on a Time or DateTime every element that is not after <Second dec.> or is the only one after it and ends the string. Refused: x other than '.' after a code that writes no point when a decimals code comes earlier, or after <Second dec.> inside the string, <Decimals,1> of a whole number, a negative Decimal that <Precision,A:B> rounds to zero (other than <Precision,1:1><Standard Format,N>), and a value other than a number with a Length.",
    tests: "No Microsoft test: al-runner issues 12214 and 10032 (the reporter's strings). Corpus PR 2963 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/datatypes/system/format/FormatCommaElement.al, FormatCommaElementTypes.al and FormatCommaElementWith.al.",
    probe: "Corpus PR 2963 (open): codeunits \"PKF Format Comma Element\", \"PKF Format Comma Types\" and \"PKF Format Comma With\".",
    awaiting: Awaiting {
        issues: &[12214, 10032],
        cases: &[
            r#"corpus-pr2963:"PKF Format Comma Element""#,
            r#"corpus-pr2963:"PKF Format Comma Types""#,
            r#"corpus-pr2963:"PKF Format Comma With""#,
        ],
        since: "2026-12-27",
    },
}
