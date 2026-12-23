BlankEnumNewLineEmptyValues => {
    id: "blank-enum-new-line-empty-values",
    assumed: "On the ListPart (AutoSplitKey, DelayedInsert) of a Card the test opened, after it moved the part with Last and Next: (1) the card opened with OpenEdit, or with OpenNew after it typed a header key no stored head holds: an empty text typed into a Text control of the new-row line leaves the line clean, however many writes left it clean before, so no line is stored for it, also when the blank Enum member is typed next; (2) under OpenNew with an empty header key that no stored head holds, the blank Enum member is accepted on that line as with a typed key; (3) the blank Enum member alone, or after an empty text, is accepted there and stores no line, and an empty text alone stores none, in each of these: OpenEdit on a stored head with no, two or ten stored lines; OpenEdit on a card with no stored head with no, one, two or ten stored lines; and after several writes on the line.",
    tests: "No pinned corpus test. A service tier of the 28 series, minor 5, al-runner issue 7380: an enum with two and with three members, Value(Format(blank member)), SetValue(blank member) and no enum input; empty texts (also from a Variant and with Value) once, repeated and into two Text controls; a text of spaces, which the line keeps and stores. A service tier of the 27 series, minor 5, and of the 28 series, minor 5, and of the 29 series, minor 0: the three openings, 0, 1, 2 and 10 stored lines (under OpenNew with stored lines the runner does not reach the new-row line, so those cells stay unserved), both enums, the member alone, an empty text alone and both.",
    probe: "pages/enum-setvalue-blank/EnumBlankOpenNewKeys.al: empty header key and an empty text typed into Descr. EnumBlankOpenNewEmpty.al: repeated empty texts, two Text controls, OpenEdit, no key typed, a text of spaces. EnumBlankOpenNewMatrix.al (corpus PR 2572): stored head or none, stored line counts.",
    awaiting: Awaiting {
        issues: &[7380],
        cases: &[
            r#"corpus-pr2544:"EBN Enum Blank Key Tests""#,
            r#"corpus-pr2561:"EBN Enum Blank Empty Tests""#,
            r#"corpus-pr2572:"EBN Enum Blank Matrix Tests""#,
        ],
        since: "2026-12-23",
    },
}
