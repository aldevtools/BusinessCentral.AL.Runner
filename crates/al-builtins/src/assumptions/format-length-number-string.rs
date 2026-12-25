FormatLengthNumberString => {
    id: "format-length-number-string",
    assumed: "Format(Value, Length, FormatString) of an Integer, a BigInteger or a Decimal with a Length other than 0 is the text of Format(Value, 0, FormatString) fitted to Length: a shorter text is padded on the left with blanks in a positive Length, a longer one is cut to its first Length characters, and a negative Length cuts to the first |Length| characters without padding. The format string itself is never read with the Length. Outside this entry, unmarked: a Decimal in a positive Length, the rows of format::length::PINNED_NUMBER_STRING_CELLS (corpus FLF Integer), and a lone <Standard Format,N> that format::length::lone_standard_format pins. Every other call with a Length is marked, a lone <Standard Format,N> that is not pinned among them, including cells that cases of FormatLengthStrings.al pin. Under a CurrReport.FormatRegion of any region Region::parse_setter knows, at every Length, 0 included, the number elements of the string write the region's thousands and decimal separators before the fit, a character that the string names in <1000Character,x> (it groups the digits of <Integer>; beside <Integer Thousand> only the whole string <Integer Thousand><1000Character,,> is read) or in a <Comma,x> after a decimals code staying, a <Comma,x> before the decimals code changing nothing (marked when the text changes; a lone <Standard Format,0> is Format(Value) and is not marked, nor is a <Precision><Standard Format> string whose text is the region's own Format of the rounded value); literal text stays. <Integer Thousand><1000Character,,> writes en-US commas under every region and without one (marked). On an Integer or a BigInteger a decimals code beside <1000Character,x> or <Comma,x> is the invalid-format error. An unknown or unread region refuses an unpinned call with a Length. A Decimal in a positive Length is also marked under a string with <1000Character, under <Sign><Integer><Decimals,3><Comma,.>, and where it cuts the text of a <Comma string other than <Precision,1:1><Standard Format,0><Comma,,>.",
    tests: "No Microsoft test: al-runner issues 8652 and 11707 (the reporters measured 618 and further cells on a real service tier). Corpus PR 2711 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/format-evaluate/format-length/FormatLengthNumberString.al, FormatLengthNumberRegion.al, FormatLengthNumberSeparators.al and FormatLengthNumberThousand.al.",
    probe: "Corpus PR 2711 (open): codeunits \"FLN Number Str Lengths\", \"FLN Number Str Region\", \"FLN Sep Tests\" and \"FLN Sep Thousand Tests\".",
    awaiting: Awaiting {
        issues: &[8652, 11707],
        cases: &[
            r#"corpus-pr2711:"FLN Number Str Lengths""#,
            r#"corpus-pr2711:"FLN Number Str Region""#,
            r#"corpus-pr2711:"FLN Sep Tests""#,
            r#"corpus-pr2711:"FLN Sep Thousand Tests""#,
        ],
        since: "2026-12-24",
    },
}
