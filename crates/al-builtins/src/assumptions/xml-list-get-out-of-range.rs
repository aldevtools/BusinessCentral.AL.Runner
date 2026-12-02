XmlListGetOutOfRange => {
    id: "xml-list-get-out-of-range",
    assumed: "XmlNodeList.Get(Index, Node) as a statement with an index outside the list raises `Index out of bounds.` with code IndexOutOfBounds, and `The parameter index must have a value greater than zero.` for index 0 (al-builtins `xml/lists.rs` `out_of_range`, table `MEASURED_GET`). Flagged for these lists, by the call, the kind of node it was called on and the count: GetChildElements(Name) of an element, 3; GetChildElements() of an element, 0, 1, 3; GetChildNodes() of an element, 0, 1, 3, and of a document, 0, 1, 2; SelectNodes(Path, List) of a document or of an element (also an XmlNode that holds one), 0, 1; SelectNodes(Path, NamespaceManager, List) of a document, 2; GetDescendantElements() of an element, 3; with the indexes -1, 0, Count+1, Count+2 and 2147483647. The pinned lists (`PINNED_GET`) are not flagged. The Boolean form returns false and leaves the variable. Every other list (another call, receiver or count) and every other index keeps its refusal.",
    tests: "No Microsoft test. al-runner issue 10044 (an outside reporter's own repro): NL.Get(2, N) on a SelectNodes list of one node fails with `Index out of bounds.`.",
    probe: "Corpus PR 1856 (\"LT Xml List Get Bounds\" XmlListGetBounds.al:133-:214; \"LT Xml List Get Receivers\" XmlListGetReceivers.al:149-:457), measured on the supported majors at the time of the probe.",
    awaiting: Awaiting {
        issues: &[10044],
        cases: &[r#"corpus-pr1856:"LT Xml List Get Bounds""#, r#"corpus-pr1856:"LT Xml List Get Receivers""#],
        since: "2026-12-02",
    },
}
