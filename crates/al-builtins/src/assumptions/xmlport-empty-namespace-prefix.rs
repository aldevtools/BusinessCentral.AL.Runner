XmlportEmptyNamespacePrefix => {
    id: "xmlport-empty-namespace-prefix",
    assumed: "An Xml port with `NamespacePrefix = ''` on a node (al-sema xmlports/empty_prefix.rs): such a node is read as a node without the property. Format = Xml, Direction = Export or Import (not Both), Encoding = UTF8, no UseLax, InlineSchema, V11 or PreserveWhiteSpace; Namespaces has named prefixes (not xml or xmlns, each once, with a uri) and at most one \"\" entry; a node names a declared prefix (an importing port may have none). Export: text, table and field elements; a `''` text or table element is the root or a child of a text element; text and field attributes of a table element below the root, without DefaultNamespace, UseDefaultNamespace = true and a \"\" entry. Import: text elements only, without those three. With DefaultNamespace, UseDefaultNamespace or a \"\" entry the root is a text element with a NamespacePrefix, `''` on it with DefaultNamespace and UseDefaultNamespace = true or with a \"\" entry alone, and a \"\" entry stands without the other two. With a \"\" entry and a root that names a prefix, BC writes the root without it, with the prefix's uri as the default namespace.",
    tests: "No Microsoft test. An outside report (al-runner issue 12531, pri-kise) has the repro.",
    probe: "Corpus PR 3084, tests/al-language/objects/xmlport/properties/namespaces/XpEmptyNsPrefixPorts.al (xmlports 69200 to 69218) and LTY17XpNsTests.Codeunit.al XpNs_BlankPrefixElements_BelowPrefixedRoot_WrittenWithoutPrefix, XpNs_BlankPrefixTableAndFieldNodes_BelowPrefixedRoot_WrittenAsWithoutProperty, XpNs_BlankPrefixRoot_WithNamespaces_WrittenWithoutPrefix, XpNs_BlankPrefix_DefaultNamespaceSettings_WrittenAsWithoutProperty, XpNs_BlankPrefix_Import_SameOutcomeAsWithoutProperty",
    awaiting: Awaiting {
        issues: &[12531],
        cases: &[r#"corpus-pr3084:"LT Y17 Xp Ns Tests""#],
        since: "2026-12-30",
    },
}
