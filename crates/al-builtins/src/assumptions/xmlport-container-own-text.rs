XmlportContainerOwnText => {
    id: "xmlport-container-own-text",
    assumed: "An XmlPort export of a container text element (a text element with children) whose OnBeforePassVariable sets its own text: Format = Xml, Direction = Export, Encoding UTF8, a default namespace (DefaultNamespace with UseDefaultNamespace = true), the container directly below the root, its children text attributes and leaf text elements, with or without a Namespaces property no element uses. The own text is written after the last child (an empty child is `<Severity />`, text with markup characters is escaped), a container whose only child is left out by Skip is written `<Status>text</Status>`; Namespaces changes only the declarations on the root. A container below a table element, a container below another container, a root with its own text and any other port property keep refusing.",
    tests: "No Microsoft test: an outside report (al-runner issue 10851) names a container element with a nested text element.",
    probe: "Corpus PR 2280, tests/al-language/xmlports/shapes-properties/XpNestedNsOwnTextTests.al: XNS_O1_Export to XNS_O6_Export (one child, an empty child, the only child skipped, two children, a text attribute on the container, markup characters), each with and without Namespaces; measured identical on every BC major the corpus covers.",
    awaiting: Awaiting {
        issues: &[10851],
        cases: &[r#"corpus-pr2280:"LT XNS Own Text Tests""#],
        since: "2026-12-15",
    },
}
