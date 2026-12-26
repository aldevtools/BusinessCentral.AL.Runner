XmlportTextColumnStates => {
    id: "xmlport-text-column-states",
    assumed: "XmlPort export of a VariableText port with one table element, no second or nested table element, and a leaf bound text element (TextType Text or BigText, MinOccurs Once or Zero, a trigger or none) as a column of its row, in any column position, when the FieldDelimiter, declared or set in OnPreXmlPort, is `<None>` or one character: the text element is written as a field element is, wrapped in the FieldDelimiter (also the default one), a delimiter, separator or line break inside its value written as it is, an empty value an empty cell. Not covered by this entry, the one shape the pinned corpus has: FieldDelimiter = '<None>' declared, TextType Text, MinOccurs Once, a value set in OnBeforePassVariable, the column right after a field element (a text element after another text element is not pinned). A delimiter of two or more characters and an unbound text element refuse. A Skip, Break or Quit in OnBeforePassVariable of the text element is the entry `xmlport-text-column-flow`.",
    tests: "No Microsoft test. An outside report (al-runner issue 6924): an export of a text element column in a table element of a VariableText port.",
    probe: "Corpus PR 2016 (commit cfd4aa2e3), tests/al-language/xmlports/shapes-properties/XpTextTableDelimiterAndStates.al, measured identical on three supported majors: XTD_Delimiter_Default_SevenValues :449 (default delimiter, values holding the separator, the delimiter, a line break and spaces), XTD_Delimiter_Declared_SevenValues :461, XTD_Delimiter_SetInOnPreXmlPort_SevenValues :473, XTD_TextElement_NeverAssigned_NoDelimiter :497, XTD_TextElement_NeverAssigned_DefaultDelimiter :509, XTD_TextElement_MinOccursZero_Empty :521, XTD_TextElement_MinOccursZero_SetForOddIds :533 (row 2 repeats the value of row 1), XTD_TextElement_BigText :545, XTD_TextElement_SetInOnAfterGetRecord :557, XTD_TextElement_FirstColumn :569.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2016:"XP XTD Tests""#],
        since: "2026-12-07",
    },
}
