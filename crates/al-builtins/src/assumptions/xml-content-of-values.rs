XmlContentOfValues => {
    id: "xml-content-of-values",
    assumed: "A value that is no XML node and no string, given to an XmlElement as content (`Create`, `Add`, `AddFirst`, `ReplaceNodes`) or to a node whose parent is an element (`AddBeforeSelf`, `AddAfterSelf`, `ReplaceWith`), is the Text `Format(V, 0, 9)` gives: Boolean, Integer, BigInteger, Decimal, Date, Time, DateTime, Duration, Guid, Option, Enum, Char and an empty RecordId. It joins the strings next to it into one text node and adds nothing when empty, like any other string (al-builtins `xml/edit.rs` `as_content`). A closing date has no closing mark. Every other value type, and content of a document, keeps its refusal.",
    tests: "No Microsoft test run on BC for this shape here. An outside suite calls `XmlElement.Create(Name, Namespace, Date)` through a Microsoft app (al-runner issue 11698).",
    probe: "Corpus PR 2442, tests/al-language/xml/XmlElement.al (the tests XmlElement_CreateAndAdd_*Content_*: one value per type through Create and Add; merged, not in the pin). The joining of adjacent values, mixed content, 0D, the closing date and the other insert methods: cells of the reporter of al-runner issue 11627 on the 27 series, minor 5, and the 28 series, minor 5. Corpus PR 2762 (same file, open): joining next to other content through the insert methods, 0D, a value behind an XmlText, Label, DateFormula, Byte and Variant.",
    awaiting: Awaiting {
        issues: &[11698],
        cases: &[r#"corpus-pr2442:"LT XmT Element""#, r#"corpus-pr2762:"LT XmT Element""#],
        since: "2026-12-25",
    },
}
