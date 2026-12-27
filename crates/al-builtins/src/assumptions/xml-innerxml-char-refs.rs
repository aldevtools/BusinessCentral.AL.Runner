XmlInnerXmlCharRefs => {
    id: "xml-innerxml-char-refs",
    assumed: "XmlElement.InnerXml writes U+0001, U+001F and U+FFFE in the value of a text as a character reference (`&#x1;`, `&#x1F;`, `&#xFFFE;`) when the text stands beside other nodes (an element, a comment, CDATA, a processing instruction, another text) or is inside a child element, at any depth; and in the attribute of a child element, at any depth, alone or beside a text, an element, a comment, CDATA or a processing instruction, where a tab is written as it is (al-builtins `xml/char_refs.rs`). The element read has no prefix, namespace or attributes. Every element between it and the value has no prefix and no attributes, with or without a namespace. The element with the attribute has no content, no prefix and no other attribute, with or without a namespace; the attribute has no prefix or namespace. A comment, CDATA or processing instruction keeps the character, as on main. A text that is its element's only child is pinned and not flagged. Every other shape keeps main's result, the character as it is and a tab in an attribute as `&#x9;`: another character XML 1.0 does not allow (also beside a measured one in the same value), an element with a prefix or with more attributes, an attribute of an element that has content.",
    tests: "No Microsoft test. al-runner issue 11371 (an outside reporter's own repro) reads a text that is its element's only child.",
    probe: "Corpus PR 2644 (\"Xml Invalid Chars Elem Paths\" XmlInvalidCharsElemPaths.Codeunit.al, the twelve tests XmlElement_InnerXml_*) and corpus PR 2688 (same codeunit, XmlElement_InnerXml_AttributeBesideCommentCDataPI_*), measured on every supported major by the corpus CI (both merged).",
    awaiting: Awaiting {
        issues: &[11371],
        cases: &[
            r#"corpus-pr2644:"Xml Invalid Chars Elem Paths"/XmlElement_InnerXml_TextBesideElement_WritesForbiddenCharAsReference"#,
            r#"corpus-pr2644:"Xml Invalid Chars Elem Paths"/XmlElement_InnerXml_TextBesideCommentCDataPI_WritesForbiddenCharAsReference"#,
            r#"corpus-pr2644:"Xml Invalid Chars Elem Paths"/XmlElement_InnerXml_ChildElementText_WritesForbiddenCharAsReference"#,
            r#"corpus-pr2644:"Xml Invalid Chars Elem Paths"/XmlElement_InnerXml_ChildElementMarkup_ReferenceOnlyInAttribute"#,
            r#"corpus-pr2644:"Xml Invalid Chars Elem Paths"/XmlElement_InnerXml_ChildElementMarkup_LineEndReferenceOnlyInAttribute"#,
            r#"corpus-pr2644:"Xml Invalid Chars Elem Paths"/XmlElement_InnerXml_AttributeOfDescendant_WritesForbiddenCharAsReference"#,
            r#"corpus-pr2644:"Xml Invalid Chars Elem Paths"/XmlElement_InnerXml_AttributeOfDescendant_KeepsTabWritesLineEndAsReference"#,
            r#"corpus-pr2688:"Xml Invalid Chars Elem Paths"/XmlElement_InnerXml_AttributeBesideCommentCDataPI_WritesForbiddenCharAsReference"#,
            r#"corpus-pr2688:"Xml Invalid Chars Elem Paths"/XmlElement_InnerXml_AttributeBesideCommentCDataPI_KeepsTabWritesLineEndAsReference"#,
        ],
        since: "2026-12-24",
    },
}
