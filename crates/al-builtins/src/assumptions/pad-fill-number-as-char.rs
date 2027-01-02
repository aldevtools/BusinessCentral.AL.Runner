PadFillNumberAsChar => {
    id: "pad-fill-number-as-char",
    assumed: "The fill argument of `Text.PadLeft` and `Text.PadRight` is a `Char`. An Integer, BigInteger, Byte, Decimal, Duration or Option passed there converts into that Char as an assignment into a Char does, before the width is looked at: the same character, the same ConversionCast error. A Variant passed there that holds an Integer, BigInteger, Byte, Decimal, Duration, Option, Boolean or Enum, or a Text or Code that is not one character, converts as one passed to a by-value Char parameter does, with that conversion's errors. A value that converts into half of a surrogate pair refuses. Three texts have their own rule in a Variant: an empty Text or Code raises TypeConversion:Format, a Text or Code of digits above 65535 and within Int32 raises the ConversionCast of that Integer, and a Text or Code of digits above Int32 raises TypeConversion:Overflow, however long it is; leading zeros do not count. The Value, GetRangeMin or GetRangeMax of a FieldRef, passed there, converts by the value it holds: an Integer, BigInteger, Decimal, Duration or Option as above, an Enum or Boolean as one held by a Variant, and any Text or Code, one character or not, raises the Conversion error. A Char and a Text or Code of one character are otherwise unchanged, held by a Variant too; every other fill refuses.",
    tests: "No Microsoft test. A standalone app on a local BC of the 28 series, minor 5: codeunit \"TXT Integer As Char Tests\".",
    probe: "Corpus PR 2846 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/datatypes/text/padleft/TXTIntegerAsChar.Codeunit.al; corpus PR 3324 adds the 50-digit and leading-zero cells",
    awaiting: Awaiting {
        issues: &[11921],
        cases: &[r#"corpus-pr2846:"TXT Integer As Char Tests""#, r#"corpus-pr3324:"TXT Integer As Char Tests""#],
        since: "2026-12-25",
    },
}
