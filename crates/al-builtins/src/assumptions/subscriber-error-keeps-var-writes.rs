SubscriberErrorKeepsVarWrites => {
    id: "subscriber-error-keeps-var-writes",
    assumed: "An event that a publisher procedure of a codeunit, table or page declares, whose subscriber raises an error: the variable handed to a `var` parameter keeps what the subscriber wrote before its error, for the code that catches it (asserterror, a TryFunction), and in an isolated event for the subscribers that follow and the publisher's caller. Types: Text, Code, Integer, BigInteger, Decimal, Boolean, Char, Byte, Date, Time, DateTime, Duration, DateFormula, Guid, Enum, a Variant that holds one of them, a Label or a TextConst (corpus pull request 2825), and another RecordId, RecordRef, JsonObject, TextBuilder, XmlDocument, List, Dictionary, codeunit or interface assigned to the parameter. The run is flagged only when the subscriber changed the value. Not measured, so the variable keeps what it held before that subscriber: a parameter of another type, an event the platform raises (a trigger event), an event of another object type.",
    tests: "Local BC of the middle of the three supported majors, standalone apps: each type caught by asserterror, the number and text types by a TryFunction too, and the four places; the publishers (integration, business, internal, table, page, a manual subscriber, an isolated event) with Text and Integer.",
    probe: "Corpus pull requests 2748 (open, al-runner issue 11444) and 2825 (open, al-runner issue 7987: a Label or a TextConst in the Variant). Pinned already for an Option: tests/al-language/types/enum-option/OptionVarMemberlessHeard.al:360-375.",
    awaiting: Awaiting {
        issues: &[11444],
        cases: &[r#"corpus-pr2748:"OVSF Tests""#, r#"corpus-pr2748:"OVSE Tests""#, r#"corpus-pr2825:"BV2 Label Readers"/Subscriber_AssertError"#, r#"corpus-pr2825:"BV2 Label Readers"/Subscriber_TryFunction"#, r#"corpus-pr2825:"BV2 Label Readers"/Subscriber_Isolated"#],
        since: "2026-12-24",
    },
}
