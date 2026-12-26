PadFillNumberAsChar => {
    id: "pad-fill-number-as-char",
    assumed: "The fill argument of `Text.PadLeft` and `Text.PadRight` is a `Char`. An Integer, BigInteger, Byte, Decimal, Duration or Option passed there converts into that Char as an assignment into a Char does, before the width is looked at: the same character, the same ConversionCast error. A Variant passed there that holds an Integer, BigInteger, Byte, Decimal, Duration, Option, Boolean or Enum, or a Text or Code that is not one character, converts as one passed to a by-value Char parameter does, with that conversion's errors. A value that converts into half of a surrogate pair refuses. A Char and a Text or Code of one character are unchanged, held by a Variant too; every other fill refuses.",
    tests: "No Microsoft test. A standalone app on a local BC of the 28 series, minor 5: codeunit \"TXT Integer As Char Tests\".",
    probe: "Corpus PR 2846 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/datatypes/text/padleft/TXTIntegerAsChar.Codeunit.al",
    awaiting: Awaiting {
        issues: &[11921],
        cases: &[r#"corpus-pr2846:"TXT Integer As Char Tests""#],
        since: "2026-12-25",
    },
}
