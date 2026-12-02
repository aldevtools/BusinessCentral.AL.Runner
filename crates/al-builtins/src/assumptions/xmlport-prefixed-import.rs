XmlportPrefixedImport => {
    id: "xmlport-prefixed-import",
    assumed: "XmlPort import (Format = Xml, Direction = Both, no DefaultNamespace, UseDefaultNamespace, UseLax, InlineSchema, PreserveWhiteSpace, XmlVersionNo = V11, FormatEvaluate or DefaultFieldsValidation = false) into a port with one Namespaces pair p = 'uri', whose schema is a root text element, one table element below it and two field elements or one field attribute and one field element below that, with no XmlName, no trigger and no MinOccurs, MaxOccurs, Occurrence, Width, AutoCalcField, Unbound, FieldValidate, SourceTableView, LinkTable or table element property other than its default. NamespacePrefix = 'p' on every node: a root written p:<root name> that declares p as 'uri' imports, element names compared with their prefix and attribute names without it; a root of the root name in no namespace, in a default namespace, with another prefix or with p bound to another uri fails with 'The element <root name> cannot be found in the object description.' (XmlPortElementNotFound); an unprefixed child element of the root or of the table element fails the schema check, the parent named in namespace 'uri'; a field attribute written p:Name fails with 'The 'uri:Name' attribute is not declared.'. NamespacePrefix on the root text element only, or on the table element only: every import fails with 'The prefix  is not defined in the Namespaces property of the XMLPort.' (XmlPortNodeProcess). NamespacePrefix on both field elements only: a root of the root name in 'uri' (by any prefix or by default) fails with 'The 'uri:<root name>' element is not declared.', a child element written p:Name where an unprefixed element is expected is named 'Name' in namespace 'uri'. In the all-prefixed port, a root of another name, a namespace the port does not declare, a prefixed child element where another is expected, an element that declares a default namespace and incomplete content keep the empty-prefix error, as before this entry; so does every port outside these layouts whose root text element and a table element carry a prefix. Any other child of the fields-only port keeps the schema error of a port without prefixes.",
    tests: "No Microsoft test. An outside report (al-runner issue 10045, SShadowS) measured the all-prefixed port's import on a BC of the middle supported major.",
    probe: "Corpus PR 1859, tests/al-language/xmlports/import/XpPrefixedImport.al: \"LT XpP Import All\" Import_Documents_Outcomes, Import_TwoRows_AndExportRoundTrip; \"LT XpP Import Root Only\", \"LT XpP Import Table Only\" and \"LT XpP Import Fields Only\" Import_Documents_Outcomes, Import_TwoRows_AndExportRoundTrip; \"LT XpP Import Mixed\" Attribute_Outcomes; measured identical on every supported major.",
    awaiting: Awaiting {
        issues: &[10045],
        cases: &[
            r#"corpus-pr1859:"LT XpP Import All""#,
            r#"corpus-pr1859:"LT XpP Import Root Only""#,
            r#"corpus-pr1859:"LT XpP Import Table Only""#,
            r#"corpus-pr1859:"LT XpP Import Fields Only""#,
            r#"corpus-pr1859:"LT XpP Import Mixed"/Attribute_Outcomes"#,
        ],
        since: "2026-12-02",
    },
}
