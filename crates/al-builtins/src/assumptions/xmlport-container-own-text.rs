XmlportContainerOwnText => {
    id: "xmlport-container-own-text",
    assumed: "An XmlPort export of a container text element (a text element with children) whose OnBeforePassVariable sets its own text: Format = Xml, Direction = Export, Encoding UTF8, a default namespace (DefaultNamespace with UseDefaultNamespace = true), the container directly below the root, its children text attributes and leaf text elements, with or without a Namespaces property no element uses. The own text is written after the last child (an empty child is `<Severity />`, text with markup characters is escaped), a container whose only child is left out by Skip is written `<Status>text</Status>`; Namespaces adds its declarations on the root; where its prefix relation makes the elements take a prefix (`xmlport-unused-namespace-prefix`: the uri of the DefaultNamespace), they are written with it, and the own text stays after the last child. The same place for a prefix uri that two prefixes share and for one with BC's namespace of the port. Measured with 0 to 3 written children. A container below a table element, a container below another container, a root with its own text and any other port property keep refusing.",
    tests: "No Microsoft test: an outside report (al-runner issue 10851) names a container element with a nested text element.",
    probe: "Corpus PR 2280, tests/al-language/xmlports/shapes-properties/XpNestedNsOwnTextTests.al: XNS_O1_Export to XNS_O6_Export (one child, an empty child, the only child skipped, two children, a text attribute on the container, markup characters), each with and without Namespaces, measured identical on every BC major the corpus covers; and corpus PR 2522 (draft), XpNestedNsOwnPrefixTests.al: XNS_P1_Export to XNS_P11_Export (the prefix relations, three children, a skipped middle child).",
    awaiting: Awaiting {
        issues: &[10851],
        cases: &[r#"corpus-pr2280:"LT XNS Own Text Tests""#, r#"corpus-pr2522:"LT XNS Own Prefix Tests""#],
        since: "2026-12-15",
    },
}
