BlankEnumNewLineEmptyValues => {
    id: "blank-enum-new-line-empty-values",
    assumed: "On the ListPart (AutoSplitKey, DelayedInsert) of a Card the test opened, after it moved the part with Last and Next: (1) the card opened with OpenEdit, or with OpenNew after it typed a header key no stored head holds: an empty text typed into a Text control of the new-row line leaves the line clean, however many writes left it clean before, so no line is stored for it, also when the blank Enum member is typed next; (2) under OpenNew with an empty header key that no stored head holds, the blank Enum member is accepted on that line as with a typed key; (3) under OpenEdit with no stored line, and after several writes on the line, the blank Enum member is accepted there as after one write.",
    tests: "No pinned corpus test. A service tier of the 28 series, minor 5, al-runner issue 7380: an enum with two and with three members, Value(Format(blank member)), SetValue(blank member) and no enum input; empty texts (also from a Variant and with Value) once, repeated and into two Text controls; a text of spaces, which the line keeps and stores.",
    probe: "pages/enum-setvalue-blank/EnumBlankOpenNewKeys.al: empty header key and an empty text typed into Descr. EnumBlankOpenNewEmpty.al: repeated empty texts, two Text controls, OpenEdit, no key typed, a text of spaces.",
    awaiting: Awaiting {
        issues: &[7380],
        cases: &[
            r#"corpus-pr2544:"EBN Enum Blank Key Tests""#,
            r#"corpus-pr2561:"EBN Enum Blank Empty Tests""#,
        ],
        since: "2026-12-23",
    },
}
