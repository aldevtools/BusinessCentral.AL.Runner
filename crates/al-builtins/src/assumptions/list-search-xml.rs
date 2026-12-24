ListSearchXml => {
    id: "list-search-xml",
    assumed: "`List.Contains`, `IndexOf`, `LastIndexOf` and `Remove` on a List of XmlNode, XmlElement, XmlDocument, XmlAttribute, XmlText, XmlCData, XmlComment, XmlProcessingInstruction, XmlDeclaration or XmlDocumentType in the states corpus codeunit \"COL List Search Xml\" does not pin (al-builtins `xml::list_search_equal`, called by `collections::search_eq`). The same node is equal and another node is not, whatever the content: detached or attached, a node of any kind in an XmlNode, a document without a root or filled in a variable nobody assigned, a node after an edit. A variable without a node (never assigned, cleared, or left by a SelectSingleNode or Attributes().Get without a hit) equals itself and its copies; against a value with a node it is not equal in a List of XmlNode or XmlDocument and raises NotInitialized naming the type in a List of any other type. An empty list finds nothing, never filled or emptied. `Remove` as a statement removes the first hit and does nothing without one. Refused, as before: two different variables that both hold no node or a document filled in a variable nobody assigned (BC tells two variables apart but not two elements of one array, the runner cannot), the XmlNode of an unassigned XmlElement against any other value than itself and its copies, or searched in an empty list, a List of XmlNodeList, XmlAttributeCollection, XmlNameTable or XmlNamespaceManager, and an XML value as a Dictionary key",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2744 (open), datatypes/list/contains/COLListSearchXmlStates.Codeunit.al, codeunit 76837: every XML type in the states above, and the refused shapes; measured on a local BC 28.5, and on 27.5, 28.5 and 29.0 by the CI of that pull request.",
    awaiting: Awaiting {
        issues: &[8173],
        cases: &[r#"corpus-pr2744:"COL List Search Xml States""#],
        since: "2026-12-24",
    },
}
