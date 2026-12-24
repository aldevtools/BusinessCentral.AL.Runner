FormatLengthNumberString => {
    id: "format-length-number-string",
    assumed: "Format(Value, Length, FormatString) of an Integer, a BigInteger or a Decimal with a Length other than 0 is the text of Format(Value, 0, FormatString) fitted to Length: a shorter text is padded on the left with blanks in a positive Length, a longer one is cut to its first Length characters, and a negative Length cuts to the first |Length| characters without padding. The format string itself is never read with the Length. Outside this entry, unmarked: a Decimal in a positive Length, the rows of format::length::PINNED_NUMBER_STRING_CELLS (corpus FLF Integer), and a lone <Standard Format,N> that format::length::lone_standard_format pins. Every other call is marked, including cells that cases of FormatLengthStrings.al pin. Under a CurrReport.FormatRegion of de-DE or fr-FR, the strings <Integer Thousand>, <Integer Thousand><Decimals>, <Sign><Integer><Decimals> and <Precision,2:2><Standard Format,0> write the region's thousands and decimal separators before the fit (marked). Under any region, another call keeps the text without a region: unmarked where a row above pins it, marked under en-US, refused otherwise.",
    tests: "No Microsoft test: al-runner issue 8652 (the reporters measured 618 and further cells on a real service tier). Corpus PR 2711 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/format-evaluate/format-length/FormatLengthNumberString.al.",
    probe: "Corpus PR 2711 (open): tests/al-language/format-evaluate/format-length/FormatLengthNumberString.al, codeunit \"FLN Number Str Lengths\".",
    awaiting: Awaiting {
        issues: &[8652],
        cases: &[r#"corpus-pr2711:"FLN Number Str Lengths""#],
        since: "2026-12-24",
    },
}
