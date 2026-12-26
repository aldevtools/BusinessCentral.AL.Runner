XmlNameTableNames => {
    id: "xml-name-table-names",
    assumed: "Which names XmlNameTable.Get finds, beyond the names the pinned corpus asks for (al-builtins `xml/name_table.rs`). Every table holds the empty name. A never-used variable holds no other. The table XmlDocument.NameTable() returns for a document read from the text `<a/>` holds the element's name and the xml and xmlns namespaces, not the prefixes `xml` and `xmlns`. A manager adds `xml`, `xmlns` and their two namespaces to a table it takes, and its own table (NameTable() of a manager that was given none) holds them too; AddNamespace adds the prefix and the namespace in any scope, and RemoveNamespace and PopScope leave them in the table. Add puts a name into the table of a document or a manager without declaring anything. Clear of a variable leaves it a never-used one, and a manager that shares the table keeps it. A copy of a variable, by assignment, by-value parameter, return value or Variant, is the same table, also of a never-used one. Every later read of such a table is flagged. Pinned and not flagged: a name that was added, except the empty one, `abc` on a never-used variable and `urn:q-y29` on the table of `<a/>` when missing (corpus:\"LT XmT XPath Namespaces\"/NameTable_Basics, corpus:\"LT XmT XPath Namespaces\"/Y29_NameTable_AssignForm_SharesTheTable). Names are compared with case. A missing name leaves the result variable as it was, a text in it included; as a statement Get raises `The key '<name>' could not be found in the collection.` with code KeyNotFound. Refused: a name nobody added on the table of any other document (one with attributes, content or a declaration, one that was edited, one built by Create, a never-assigned one).",
    tests: "No Microsoft test found.",
    probe: "Corpus PR 2676 (XmlXPathNamespaces.al: XmlDocument_NameTable_BareDocument_HoldsElementNameAndReservedNamespaces, XmlNameTable_Get_NeverUsedVariable_FindsNoName, XmlNameTable_Get_AfterAdd_FindsTheAddedNameOnly, XmlNameTable_Get_EmptyNameIsHeld_MissingNameKeepsResult, XmlNameTable_Get_Statement_MissingNameThrows, XmlNameTable_Get_StatementOnDocumentAndManagerTable_MissingNameThrows, XmlNameTable_Add_ManagerTable_DeclaresNothing, XmlNamespaceManager_NameTable_VariableTable_GetsTheReservedNames, XmlNamespaceManager_NameTable_OwnTable_IsSharedAndKeepsRemovedNames, XmlNameTable_Add_DocumentTable_NextTableDoesNotHoldIt, XmlNamespaceManager_NameTable_DocumentTable_KeepsNamesAfterRemoveAndPopScope, XmlNameTable_Copy_SharesTheTable), measured on a local service tier of the 28 series, minor 5, on 2026-12-24.",
    awaiting: Awaiting {
        issues: &[9507],
        cases: &[
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlDocument_NameTable_BareDocument_HoldsElementNameAndReservedNamespaces"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNameTable_Get_NeverUsedVariable_FindsNoName"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNameTable_Get_AfterAdd_FindsTheAddedNameOnly"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNameTable_Get_EmptyNameIsHeld_MissingNameKeepsResult"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNameTable_Get_Statement_MissingNameThrows"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNameTable_Get_StatementOnDocumentAndManagerTable_MissingNameThrows"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNameTable_Add_ManagerTable_DeclaresNothing"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_NameTable_VariableTable_GetsTheReservedNames"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_NameTable_OwnTable_IsSharedAndKeepsRemovedNames"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNameTable_Add_DocumentTable_NextTableDoesNotHoldIt"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNamespaceManager_NameTable_DocumentTable_KeepsNamesAfterRemoveAndPopScope"#,
            r#"corpus-pr2676:"LT XmT XPath Namespaces"/XmlNameTable_Copy_SharesTheTable"#,
        ],
        since: "2026-12-24",
    },
}
