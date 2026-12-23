BlankEnumNewLineEmptyValues => {
    id: "blank-enum-new-line-empty-values",
    assumed: "On the ListPart (AutoSplitKey, DelayedInsert) of a Card the test opened with OpenNew, after it typed the header's key and moved the part with Last and Next: (1) an empty text typed into a Text control of the new-row line leaves the line clean, so no line is stored for it, also when the blank Enum member is typed next; (2) with an empty header key the blank Enum member is accepted on that line as with a typed key.",
    tests: "No pinned corpus test. A service tier of the 28 series, minor 5, al-runner issue 7380: an enum with two and with three members, Value(Format(blank member)), SetValue(blank member) and no enum input.",
    probe: "pages/enum-setvalue-blank/EnumBlankOpenNewKeys.al: empty header key with and without a typed Descr; an empty text typed into Descr of the new-row line.",
    awaiting: Awaiting {
        issues: &[7380],
        cases: &[r#"corpus-pr2544:"EBN Enum Blank Key Tests""#],
        since: "2026-12-23",
    },
}
