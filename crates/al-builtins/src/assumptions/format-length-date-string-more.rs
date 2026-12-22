FormatLengthDateStringMore => {
    id: "format-length-date-string-more",
    assumed: "`Format(Value, Length, FormatString)` of a Date, a Time or a DateTime with a Length other than 0, under the format strings `<Day,2><Month,2><Year4>`, `<Year,2><Month,2><Day,2>`, `<Day,2>.<Month,2>.<Year4>.`, `<Day,2>/<Month,2>/<Year4>`, `-<Month,2>-<Day,2>`, `<Hours,2><Minutes,2><Seconds,2>`, `<Hours,2>:<Minutes,2>:<Seconds,2>`, `<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2>`, `<Hours24,2><Filler Character,0><Minutes,2><Seconds,2>`, `<Hours24>:<Minutes,2>:<Seconds,2>`, `<Hours24,2>:<Minutes,2>:<Seconds,2>` and `<Hours24,2><Minutes,2>`: the format string gives its text first, then a Length below the text's length cuts it to its first |Length| characters (both signs), a longer positive Length pads it on the left with blanks, and a negative Length as long as or longer than the text keeps it; an undefined Date or DateTime has the empty text (al-builtins `format::length::string_length_cell` over `DATE_STRING_MORE_CELLS`, the cut in `formatstr::format_codes` by `format::length::cuts_to_length`). Runs only for the exact cells the probe measured: the kind of value (defined, closing or undefined Date; defined or undefined Time; defined or undefined DateTime), the exact format string, the length of the text without a Length and the exact Length (the rows of `DATE_STRING_MORE_CELLS`), in the session's own culture. Refused: every other Length, string and kind, and every call under `CurrReport.FormatRegion`.",
    tests: "No Microsoft test. Lost passes of a partner suite (al-runner issue 9781); the partner suite is not evidence.",
    probe: "Corpus PR 1741 (open), format-evaluate/format-length/FormatLengthDateStringMore.al, codeunit 87291: the strings above with the lengths of each row, measured on the three majors of the corpus CI matrix with identical results.",
    awaiting: Awaiting {
        issues: &[9781],
        cases: &[r#"corpus-pr1741:"FLN Date String Lengths 2""#],
        since: "2026-11-30",
    },
}
