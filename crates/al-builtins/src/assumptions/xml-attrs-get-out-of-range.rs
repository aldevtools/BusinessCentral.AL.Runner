XmlAttrsGetOutOfRange => {
    id: "xml-attrs-get-out-of-range",
    assumed: "XmlAttributeCollection.Get(Index, Attribute) as a statement with an index outside the collection raises the index itself as the text (`3`, `0`, `-1`, `2147483647`) with code IndexOutOfBounds (al-builtins `xml/attrs.rs` `attrs_get_index`). Flagged: an element of two attributes or of none, the indexes -1, 0, Count+1, Count+2 and 2147483647. The Boolean form returns false and leaves the variable. Every other attribute count and index keeps its refusal.",
    tests: "No Microsoft test. al-runner issue 10044 (an outside reporter) reports the node list form of the same error; the attribute form is the probe's.",
    probe: "Corpus PR 1856 (\"LT Xml List Get Bounds\", AttributeCollection_TwoAttributes, AttributeCollection_NoAttributes), measured on the supported majors at the time of the probe.",
    awaiting: Awaiting {
        issues: &[10044],
        cases: &[r#"corpus-pr1856:"LT Xml List Get Bounds""#],
        since: "2026-12-02",
    },
}
