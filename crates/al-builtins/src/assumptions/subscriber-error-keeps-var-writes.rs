SubscriberErrorKeepsVarWrites => {
    id: "subscriber-error-keeps-var-writes",
    assumed: "An event of a codeunit whose subscriber raises an error: the variable handed to a `var` parameter keeps what the subscriber wrote before its error, for the code that catches it (asserterror, a TryFunction). Types: Text, Code, Integer, BigInteger, Decimal, Boolean, Date, Time, DateTime, Duration, Guid, Enum, and a Variant that holds one of them; into a local, a global, a record field and an array element. The run is flagged only when the subscriber changed the value. Not measured, so the variable keeps what it held before that subscriber: a parameter of another type (Char, Byte, DateFormula, RecordId, an object assigned anew), an event of a table or a page, a trigger event, a subscriber of an isolated event whose error is caught.",
    tests: "Local BC of the middle of the three supported majors, standalone app: each type caught by asserterror, the number and text types by a TryFunction too, and the four places.",
    probe: "Corpus pull request NUMBER (open, al-runner issue 11444). Pinned already for an Option: tests/al-language/types/enum-option/OptionVarMemberlessHeard.al:360-375.",
    awaiting: Awaiting {
        issues: &[11444],
        cases: &[r#"corpus-pr2651:"OVM Direct Callers Tests""#],
        since: "2026-12-24",
    },
}
