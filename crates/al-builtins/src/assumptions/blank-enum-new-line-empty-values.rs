BlankEnumNewLineEmptyValues => {
    id: "blank-enum-new-line-empty-values",
    assumed: "On the ListPart (AutoSplitKey, DelayedInsert) of a Card the test opened, after it moved the part with Last and Next: (1) the card opened with OpenEdit, or with OpenNew after it typed a header key no stored head holds: an empty text typed into a Text control of the new-row line leaves the line clean, however many writes left it clean before, so no line is stored for it, also when the blank Enum member is typed next; (2) under OpenNew with an empty header key that no stored head holds, the blank Enum member is accepted on that line as with a typed key; (3) the blank Enum member alone, or after an empty text, is accepted there and stores no line, and an empty text alone stores none, in each of these: OpenEdit on a stored head with no, two or ten stored lines; OpenEdit on a card with no stored head with no, one, two or ten stored lines; and after several writes on the line; (4) the same, with no line stored, when the stored head's key is blank or a second head is stored (also with lines of its own), and under OpenNew when another head is stored; (5) under OpenEdit, three members, the blank Enum member alone as the only write after no call, Last, Next or New: stored on the existing row the part stands on, else no line is stored; (6) under OpenView, two and three members, after Last and Next the part stays on its one stored row and the member is stored there.",
    tests: "No pinned corpus test. A service tier of the 28 series, minor 5, al-runner issue 7380: an enum with two and with three members, Value(Format(blank member)), SetValue(blank member) and no enum input; empty texts (also from a Variant and with Value) once, repeated and into two Text controls; a text of spaces, which the line keeps and stores. A service tier of the 27 series, minor 5, and of the 28 series, minor 5, and of the 29 series, minor 0: the three openings, 0, 1, 2 and 10 stored lines (under OpenNew with stored lines the runner does not reach the new-row line, so those cells stay unserved), both enums, the member alone, an empty text alone and both. The same three versions, the member alone: stored head with a blank key or H1, a second head with and without a line, no head; after no call, First, Last, Next and New; OpenView with one stored line.",
    probe: "pages/enum-setvalue-blank/EnumBlankOpenNewKeys.al: empty header key and an empty text typed into Descr. EnumBlankOpenNewEmpty.al: repeated empty texts, two Text controls, OpenEdit, no key typed, a text of spaces. EnumBlankOpenNewMatrix.al (corpus PR 2572): stored head or none, stored line counts. EnumBlankOpenNewHeaders.al (corpus PR 2572): stored headers, calls before the write, OpenView.",
    awaiting: Awaiting {
        issues: &[7380],
        cases: &[
            r#"corpus-pr2544:"EBN Enum Blank Key Tests""#,
            r#"corpus-pr2561:"EBN Enum Blank Empty Tests""#,
            r#"corpus-pr2572:"EBN Enum Blank Matrix Tests""#,
            r#"corpus-pr2572:"EBN Enum Blank Header Tests""#,
        ],
        since: "2026-12-23",
    },
}
