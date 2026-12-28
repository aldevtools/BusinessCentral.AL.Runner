VariantToDateTimeContents => {
    id: "variant-to-date-time-contents",
    assumed: "Variant2Date of a Variant that holds a DateTime gives its date part and Variant2Time its time part, as DT2Date and DT2Time do; an undefined DateTime gives 0D or 0T without an error. The measured contents that are neither raise InvalidType, 'The supplied object is not of type Microsoft.Dynamics.Nav.Runtime.NavDate.' or '...NavTime.': an empty or cleared Variant, Date (Variant2Time), Time (Variant2Date), Integer, BigInteger, Decimal, Duration, Text, Code, Label, Boolean, Guid, DateFormula, Option, Enum, Char, Byte, Record, RecordRef, RecordId and Codeunit. Every other content stays refused (al-builtins `native/values.rs`).",
    tests: "No Microsoft test. Al-runner issue 12215, an outside report.",
    probe: "Corpus PR 2963 (open): datatypes/system/data-type/Variant2DateTimeSources.al and Variant2DateTimeObjects.al, measured on local service tiers of the 28 series and the 29 series.",
    awaiting: Awaiting {
        issues: &[12215],
        cases: &[r#"corpus-pr2963:"PKF Variant2Date DateTime""#, r#"corpus-pr2963:"PKF Variant2Date Refused""#],
        since: "2026-12-27",
    },
}
