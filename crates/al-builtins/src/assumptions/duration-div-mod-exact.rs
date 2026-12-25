DurationDivModExact => {
    id: "duration-div-mod-exact",
    assumed: "`div` and `mod` with a Duration on a side. Between a Duration and a whole number (Integer, BigInteger, Char, Byte, Option) on either side they are exact on the milliseconds: `mod` is a BigInteger, `div` is a Decimal of the exact quotient kept to 18 significant digits, half away from zero (9223372036854775807 ms div 2 is 4611686018427387900). Two Durations give the exact BigInteger. Between a Duration and a Decimal both sides are kept to 18 significant digits first, a `div` result is too, and the result is a Decimal (9223372036854775807 ms div 2.0 is 4611686018427387910, 9223372036854775807 ms mod 100000.0 is 75810, mod 100000 is 75807).",
    tests: "No Microsoft test: issue 11715.",
    probe: "Corpus pull request PRNUM (open), tests/al-language/types/duration/DurationDivModLargeQuotient.al, measured on a local Business Central of the 28 series, minor 5; result kinds of small values for every number type on either side: tests/al-language/types/operators-expressions/div-mod-result-type/DivDuration.al, ModDuration.al (merged, not pinned).",
    awaiting: Awaiting {
        issues: &[],
        cases: &["corpus-prPRNUM:\"BV2 Duration Large\"/Duration_DivInt_Large", "corpus-prPRNUM:\"BV2 Duration Large\"/Duration_DivDecimal_Large", "corpus-prPRNUM:\"BV2 Duration Large\"/Duration_DivBigInt_Large", "corpus-prPRNUM:\"BV2 Duration Large\"/Duration_DivLeft_Large"],
        since: "2026-12-25",
    },
}
