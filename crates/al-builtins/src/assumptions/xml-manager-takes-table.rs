XmlManagerTakesTable => {
    id: "xml-manager-takes-table",
    assumed: "XmlNamespaceManager.NameTable(Table) and NameTable := Table start the manager again: every declaration and every open scope is gone, whichever table it takes (al-builtins `xml/manager.rs`). Measured for one declaration, two prefixes with a default namespace, an open and a closed scope; for the table of a document, of a never-used variable and one with a name, of another manager, the same table again and the manager's own; read with LookupNamespace, HasNamespace, LookupPrefix, SelectNodes and SelectSingleNode, and after a PopScope, a PushScope with a new declaration, a RemoveNamespace and an AddNamespace that follow. A copy of the variable is the same manager and loses the same. Every later read is flagged, also in another test. Pinned and not flagged: one declaration of a named prefix in the base scope and the new table of a document, read before the manager is changed again with LookupNamespace of a prefix that is gone and with SelectNodes (corpus:\"LT XmT XPath Namespaces\"/Y29_NameTable_AssignForm_AfterAddNamespace).",
    tests: "No Microsoft test found.",
    probe: "Corpus PR 2676 (XmlXPathNamespaces.al: XmlNamespaceManager_NameTable_DocumentTable_DropsOneDeclaration, XmlNamespaceManager_NameTable_DocumentTable_DropsAllDeclarations, XmlNamespaceManager_NameTable_DocumentTable_ScopesDoNotBringDeclarationsBack, XmlNamespaceManager_RemoveNamespace_AfterNameTable_IsSilent, XmlNamespaceManager_NameTable_OpenScope_DropsBothScopes, XmlNamespaceManager_NameTable_ClosedScope_DropsDeclarations, XmlNamespaceManager_NameTable_SameOrOwnOrSecondTable_DropsDeclarations, XmlNamespaceManager_NameTable_VariableTable_DropsDeclarations, XmlNamespaceManager_NameTable_TableOfAnotherManager_DropsDeclarations, XmlNamespaceManager_NameTable_ReadBack_KeepsDeclarations, XmlNamespaceManager_Copy_SharesTheManager), measured on a local service tier of the 28 series, minor 5, on 2026-12-24.",
    awaiting: Awaiting {
        issues: &[9507],
        cases: &[
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_NameTable_DocumentTable_DropsOneDeclaration"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_NameTable_DocumentTable_DropsAllDeclarations"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_NameTable_DocumentTable_ScopesDoNotBringDeclarationsBack"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_RemoveNamespace_AfterNameTable_IsSilent"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_NameTable_OpenScope_DropsBothScopes"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_NameTable_ClosedScope_DropsDeclarations"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_NameTable_SameOrOwnOrSecondTable_DropsDeclarations"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_NameTable_VariableTable_DropsDeclarations"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_NameTable_TableOfAnotherManager_DropsDeclarations"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_NameTable_ReadBack_KeepsDeclarations"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_Copy_SharesTheManager"#,
        ],
        since: "2026-12-24",
    },
}
