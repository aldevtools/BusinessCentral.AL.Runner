XmlListGetOutOfRange => {
    id: "xml-list-get-out-of-range",
    assumed: "XmlNodeList.Get(Index, Node) as a statement with an index outside the list raises `Index out of bounds.` with code IndexOutOfBounds, and `The parameter index must have a value greater than zero.` for index 0 (al-builtins `xml/lists.rs` `out_of_range`). Flagged: the lists and indexes the corpus does not pin: a SelectNodes(Path, List) list of none or one node, a GetChildNodes() list of none, a GetChildElements() list of three, and for the lists of three and of none the indexes Count+2 and 2147483647 (the pin has -1, 0, Count+1 and an empty list's index 1). The Boolean form returns false and leaves the variable, for the same lists. Every other list (GetDescendantElements, GetDescendantNodes, the namespace manager forms, GetChildNodes with nodes, a list of another size) and every other index keeps its refusal.",
    tests: "No Microsoft test. al-runner issue 10044 (an outside reporter's own repro): NL.Get(2, N) on a SelectNodes list of one node fails with `Index out of bounds.`.",
    probe: "Corpus PR 1856 (\"LT Xml List Get Bounds\", NodeList_SelectNodes_OneNode, NodeList_SelectNodes_NoMatch, NodeList_GetChildNodes_Empty, NodeList_GetChildElements_Three), measured on the supported majors at the time of the probe.",
    awaiting: Awaiting {
        issues: &[10044],
        cases: &[r#"corpus-pr1856:"LT Xml List Get Bounds""#],
        since: "2026-12-02",
    },
}
