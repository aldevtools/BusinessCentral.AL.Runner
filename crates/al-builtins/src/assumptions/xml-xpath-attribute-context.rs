XmlXpathAttributeContext => {
    id: "xml-xpath-attribute-context",
    assumed: "SelectNodes and SelectSingleNode with an attribute as the context node evaluate no XPath (al-builtins `xml/attr_context.rs`): with the result used they answer false, SelectNodes leaves an empty list, SelectSingleNode leaves its node variable as it was, and the last error stays as it was; as a statement both raise `The requested operation is not supported.` with code NotSupportedOperation. Measured for an XmlNode that holds an attribute (from XmlDocument.SelectSingleNode, from a SelectNodes list, from XmlAttribute.AsXmlNode, a detached attribute, an attribute of an element in no document, a namespace declaration) and an XmlAttribute, with and without a namespace manager, for paths up the tree (`..`, `parent::*`, `ancestor::*`, `../x`), to the node itself (`.`, `self::node()`), absolute paths, and paths that are no XPath; a path that is no XPath gives the same answer, so the receiver is checked before the path is read and every path takes the rule. Flagged for every shape except an XmlAttribute receiver with the result used and a path corpus:\"LT P97 Attr Query\" selects, which that file pins.",
    tests: "No Microsoft test. al-runner issue 10153 (an outside reporter's own repro): N.SelectSingleNode('..', N) with N an attribute answers false on the reporter's BC and leaves N as the attribute.",
    probe: "Corpus PR 1883 (\"LT Xml Attr XPath Context\" XmlAttrXPathContext.al), measured on a local service tier of each of the three majors of the corpus CI matrix, with identical results.",
    awaiting: Awaiting {
        issues: &[10153],
        cases: &[r#"corpus-pr1883:"LT Xml Attr XPath Context""#],
        since: "2026-12-03",
    },
}
