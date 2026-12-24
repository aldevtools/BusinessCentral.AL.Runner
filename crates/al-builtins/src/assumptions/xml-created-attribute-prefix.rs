XmlCreatedAttributePrefix => {
    id: "xml-created-attribute-prefix",
    assumed: "The prefix of an attribute made with a namespace (al-builtins `xml/prefixes.rs`). With the XML namespace it is `xml` and with the xmlns namespace `xmlns`, without a declaration: detached, on an element with or without other declarations, on the root of a document and removed again, for XmlAttribute.Create, and for the XML namespace XmlElement.SetAttribute. With another namespace, made by XmlAttribute.Create and added to an element without a prefix, a namespace or a parent, it is the first declaration of the namespace on that element, also when that one was added after the attribute, when a second one follows or when a second attribute of the namespace does; with only another namespace declared it has none. XmlElement.WriteTo(Text) of a detached element whose only content is an attribute `xml:space` that XmlAttribute.Create made raises the argument error unless its value is `default` or `preserve`. Refused: writing such a value in every other way (an XmlNode variable, a document, a parent, an OutStream, write options, InnerXml, an element with more in it, SetAttribute, a value set later, a copy), and XmlAttribute.Create in the xmlns namespace with an empty value or the XML namespace as value. Every later read of such an attribute is flagged. XmlAttribute.CreateNamespaceDeclaration declares the XML namespace as `xml`; with another prefix it raises the argument error.",
    tests: "No Microsoft test found.",
    probe: "Corpus PR 2676 (XmlAttributes.al: XmlAttribute_Name_XmlNamespace_HasPrefixXml, XmlAttribute_Name_XmlNamespaceDeclared_HasPrefixXml, XmlAttribute_CreateNamespaceDeclaration_XmlNamespaceOtherPrefix_Throws, XmlElement_WriteTo_XmlSpaceInvalidValue_Throws, XmlAttribute_Create_XmlnsNamespace_IsNamedAndWrittenAsDeclaration, XmlAttribute_NamespacePrefix_IsTheFirstDeclarationOfItsNamespace), measured on a local service tier of the 28 series, minor 5, on 2026-12-24.",
    awaiting: Awaiting {
        issues: &[9507],
        cases: &[
            r#"corpus-pr2676:"LT XmT Attributes"/XmlAttribute_Name_XmlNamespace_HasPrefixXml"#,
            r#"corpus-pr2676:"LT XmT Attributes"/XmlAttribute_Name_XmlNamespaceDeclared_HasPrefixXml"#,
            r#"corpus-pr2676:"LT XmT Attributes"/XmlAttribute_CreateNamespaceDeclaration_XmlNamespaceOtherPrefix_Throws"#,
            r#"corpus-pr2676:"LT XmT Attributes"/XmlElement_WriteTo_XmlSpaceInvalidValue_Throws"#,
            r#"corpus-pr2676:"LT XmT Attributes"/XmlAttribute_Create_XmlnsNamespace_IsNamedAndWrittenAsDeclaration"#,
            r#"corpus-pr2676:"LT XmT Attributes"/XmlAttribute_NamespacePrefix_IsTheFirstDeclarationOfItsNamespace"#,
        ],
        since: "2026-12-24",
    },
}
