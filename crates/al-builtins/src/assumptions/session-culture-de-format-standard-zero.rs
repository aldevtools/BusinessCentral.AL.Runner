SessionCultureDeFormatStandardZero => {
    id: "session-culture-de-format-standard-zero",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), the format string `<Standard Format,0>` selects the measured standard-format-0 cell of the value's type: `Format(true, 0, '<Standard Format,0>')` is `Ja`, `Format(1234.5, 0, '<Standard Format,0>')` is `1.234,5`, and the Date, Time and DateTime cells are the standard-0 cells measured for de-DE. A type whose standard 0 is not measured, and every other format string, refuses through `crate::culture` (al-builtins `formatstr.rs` `format_with_field_places`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-09 produced both cells; the corpus probe in corpus PR 2093 (`SessionCultureDe.al`) pins them.",
    probe: "A corpus case run in a de-DE session: Format of a Boolean and a Decimal with `<Standard Format,0>`, and a refused format string.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["corpus-pr2093:\"LT Session Culture De\"/De_Date_Enum_Filters_And_StandardZero"],
        since: "2026-12-09",
    },
}
