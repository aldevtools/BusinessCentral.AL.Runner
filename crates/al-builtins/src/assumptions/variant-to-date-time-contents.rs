VariantToDateTimeContents => {
    id: "variant-to-date-time-contents",
    assumed: "Variant2Date of a Variant that holds a DateTime gives its date part and Variant2Time its time part, as DT2Date and DT2Time do; an undefined DateTime gives 0D or 0T without an error. Every content other than a Date or DateTime (Variant2Date) or a Time or DateTime (Variant2Time) raises InvalidType, 'The supplied object is not of type Microsoft.Dynamics.Nav.Runtime.NavDate.' or '...NavTime.'. Measured contents: Date, Time, Integer, BigInteger, Decimal, Duration, Text, Code, Boolean, Guid, Record, RecordId, DateFormula, an empty and a cleared Variant (al-builtins `native/values.rs`).",
    tests: "No Microsoft test. Al-runner issue 12215, an outside report.",
    probe: "Corpus PR 2963 (open): datatypes/system/data-type/Variant2DateTimeSources.al, measured on local service tiers of the 28 series and the 29 series.",
    awaiting: Awaiting {
        issues: &[12215],
        cases: &[r#"corpus-pr2963:"PKF Variant2Date DateTime""#, r#"corpus-pr2963:"PKF Variant2Date Refused""#],
        since: "2026-12-27",
    },
}
