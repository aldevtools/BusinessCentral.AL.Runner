XmlAttrsGetOutOfRange => {
    id: "xml-attrs-get-out-of-range",
    assumed: "XmlAttributeCollection.Get(Index, Attribute) as a statement with an index outside the collection raises the index itself as the text (`3`, `0`, `-1`, `2147483647`) with code IndexOutOfBounds (al-builtins `xml/attrs.rs` `attrs_get_index`). The collection counts the element's namespace declarations. Flagged for a collection of 0, 1, 2 or 3 entries and the indexes -1, 0, Count+1, Count+2 and 2147483647; measured on parsed elements with and without namespace declarations and on elements built with SetAttribute, Add(XmlAttribute), SetAttribute(Name, Namespace, Value) and CreateNamespaceDeclaration. The Boolean form returns false and leaves the variable. Every other count and index keeps its refusal.",
    tests: "No Microsoft test. al-runner issue 10044 (an outside reporter's own repro) reports the node list form of the same error; the attribute form is the probe's.",
    probe: "Corpus PR 1856 (\"LT Xml List Get Bounds\" XmlListGetBounds.al:234, :261; \"LT Xml List Get Receivers\" XmlListGetReceivers.al:479-:651), measured on the supported majors at the time of the probe.",
    awaiting: Awaiting {
        issues: &[10044],
        cases: &[r#"corpus-pr1856:"LT Xml List Get Bounds""#, r#"corpus-pr1856:"LT Xml List Get Receivers""#],
        since: "2026-12-02",
    },
}
