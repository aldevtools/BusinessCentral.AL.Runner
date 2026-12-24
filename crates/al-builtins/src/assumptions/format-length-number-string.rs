FormatLengthNumberString => {
    id: "format-length-number-string",
    assumed: "Format(Value, Length, FormatString) of an Integer, a BigInteger or a Decimal whose format string is not one lone <Standard Format,N> is Format(Value, 0, FormatString) fitted to Length: a shorter text is padded on the left with blanks in a positive Length, a longer one is cut to its first Length characters, and a negative Length cuts to the first |Length| characters without padding. The cells that a pinned line or assumption format-length-integer-string measures keep theirs. Runs only where the text the format string gives in that Length is that fitted text; a string whose own path pads a longer text without cutting it (some `<Comma,x>` and text codes) refuses.",
    tests: "No Microsoft test: al-runner issue 8652 (the reporters measured 618 and further cells on a real service tier). Corpus PR 2711 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/format-evaluate/format-length/FormatLengthNumberString.al.",
    probe: "Corpus PR 2711 (open): tests/al-language/format-evaluate/format-length/FormatLengthNumberString.al, codeunit \"FLN Number Str Lengths\".",
    awaiting: Awaiting {
        issues: &[8652],
        cases: &[r#"corpus-pr2711:"FLN Number Str Lengths""#],
        since: "2026-12-24",
    },
}
