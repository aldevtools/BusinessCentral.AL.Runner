FormatLengthDateStandard => {
    id: "format-length-date-standard",
    assumed: "`Format(Date, Length, StandardFormat)` with a Length other than 0 in standard formats 1 to 8, for the cells no cited line measures, under language 1033: a Length as long as the text keeps it, a longer positive Length pads it on the left with blanks and a longer negative one keeps it; a blank Date has the empty text (al-builtins `format::length::date_standard_cell` over `DATE_STANDARD_CELLS`). Runs only for the cells the probe measured: a defined Date in formats 1 to 7, a closing Date in formats 1 and 2 (both signs), a blank Date in formats 3 to 8. A shorter Length cuts the text and ran before this entry. A defined Date in formats 1 to 4 with a positive Length is pinned (corpus:\"FLN Length Neighbors\"/Date_Length_OtherFormats) and marks nothing. This entry serves no closing Date in another standard format, no DateTime, no Time, no other language and nothing under `CurrReport.FormatRegion`; what other rules answer for those is unchanged.",
    tests: "No Microsoft test is cited.",
    probe: "corpus PR 2601, tests/al-language/format-evaluate/format-length/FormatLengthDateStandard.al, codeunit \"FLN Date Std Lengths\": a defined Date :55-:68 and :106-:170, a closing Date :229-:242, a blank Date :327-:350, a Date field, a literal and StrSubstNo arguments :390-:449. 9 of 9 pass on every major the corpus CI runs (run 51371990715).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2601:"FLN Date Std Lengths""#],
        since: "2026-12-23",
    },
}
