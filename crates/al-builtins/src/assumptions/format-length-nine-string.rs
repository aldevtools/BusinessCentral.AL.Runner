FormatLengthNineString => {
    id: "format-length-nine-string",
    assumed: "`Format(Value, Length, '<Standard Format,9>')` of a Date, a closing Date, 0D or 0DT pads a shorter text on the left with blanks in a positive Length, cuts a longer text to its first |Length| characters and keeps a shorter or equal text in a negative Length. A closing Date gives the text of the Date; 0D and 0DT give an empty text. Runs only for the cells of `NINE_STRING_CELLS`, each by the kind of value and the exact Length, in the session's own culture.",
    tests: "Corpus PR 2613 measures 0D, 0DT, a Date and a closing Date at lengths 0, 3, 10, 12, 30, -3, -10, -12 and -30 under the string.",
    probe: "Corpus PR 2613, format-evaluate/format-length/FormatLengthNeighbors.al, codeunit 96389.",
    awaiting: Awaiting {
        issues: &[10552],
        cases: &[r#"corpus-pr2613:"FLN Length Neighbors"/StandardFormatString9_Length_Row"#],
        since: "2026-12-23",
    },
}
