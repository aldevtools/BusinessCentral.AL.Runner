ClearHeldXmlAttribute => {
    id: "clear-held-xmlattribute",
    assumed: "Clear of an XmlAttribute variable that holds an attribute (al-builtins `native/values.rs` `clear`) leaves that variable never assigned and changes nothing else. Name and Value raise NotInitialized. The other members of an XmlAttribute that holds nothing stay refused, never assigned or cleared (GetParent answers on a never-assigned one only); SelectNodes and SelectSingleNode are the entry `xml-xpath-attribute-context`. A second XmlAttribute variable and an XmlNode that hold the attribute keep it and stay linked to it, the element and its document keep it, and Get finds it again. Measured for an attribute on the root of a document, one with a prefix, a namespace declaration, an `xml:` attribute, one on a nested element, one on an element of no document, one made by XmlAttribute.Create with and without a namespace, and one removed from its element; and for a local, a global, a value parameter (the caller's variable keeps the attribute), a var parameter, one element of an array and a whole array.",
    tests: "No Microsoft test. The pinned corpus shows the cleared variable only: corpus:\"LT Y7 Xml Attr Get Missing\"/Y7_AttrGet_EmptyNamespace_Expression, and the Setup of corpus:\"LT Xml Attr XPath Context\".",
    probe: "Corpus PR 2639 (open; \"LT UL Clear Xml Ref\" ClearXmlAttribute_*, UlClearXmlRef.al), measured on a local service tier of the 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[11212],
        cases: &[
            r#"corpus-pr2639:"LT UL Clear Xml Ref"/ClearXmlAttribute_MembersOfClearedVariable_RaiseNotInitializedExceptAsXmlNode"#,
            r#"corpus-pr2639:"LT UL Clear Xml Ref"/ClearXmlAttribute_EveryKindOfAttribute_VariableIsNotInitialized"#,
            r#"corpus-pr2639:"LT UL Clear Xml Ref"/ClearXmlAttribute_SecondVariableAndNode_KeepTheAttribute"#,
            r#"corpus-pr2639:"LT UL Clear Xml Ref"/ClearXmlAttribute_AttributeOnElement_StaysOnTheElement"#,
            r#"corpus-pr2639:"LT UL Clear Xml Ref"/ClearXmlAttribute_ValueSetThroughSecondVariable_ShowsInNodeAndElement"#,
            r#"corpus-pr2639:"LT UL Clear Xml Ref"/ClearXmlAttribute_ParameterArrayAndGlobal_ClearsOnlyThatVariable"#,
        ],
        since: "2026-12-23",
    },
}
