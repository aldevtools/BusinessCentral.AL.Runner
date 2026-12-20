XmlXpathNodeSkipsDocType => {
    id: "xml-xpath-node-skips-doctype",
    assumed: "The XPath test `node()` never matches the document type of an XmlDocument: `//node()`, `/node()` and `preceding-sibling::node()` of a document that has a document type list its comment, its processing instruction and its root, not the document type (`GetChildNodes()` of the same document lists the document type, and the XML declaration is in neither list). Only a `node()` the caller wrote is covered: the steps the parser adds itself (the step for `//`, and `.` and `..`) also match the document type and answer as on main, so `//a` and `//.` record nothing (a following step on a sibling axis may start from the document type, as on main). Every other XPath test, and a document without a document type, answer as before.",
    tests: "No Microsoft test run on BC for this shape here. Found while measuring XmlElement.Create with a node list for runner pull request 10981, review round 4.",
    probe: "Corpus branch p1220-review-cells (commit 745be032411635aa9d84ae9ce0aad1a3d37db86a, no pull request yet), tests/al-language/xml/XmlElementCreateNodeList.al, test codeunit \"LT Xml CreateList Cells\": XPath_Doc_AllNodes, XPath_Root_PrecedingSibling, XPath_Doc_RootChildren. Observed on a local BC of each of the three supported majors, the same on all three.",
    awaiting: Awaiting {
        issues: &[10977],
        cases: &["no-open-probe:XmlElementCreateNodeList"],
        since: "2026-12-20",
    },
}
