SessionCultureDeFormatDecimal => {
    id: "session-culture-de-format-decimal",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), `Format` of a Decimal in the standard format 0 writes the point as the group separator and the comma as the decimal separator: `1.5` is `1,5`, `-0.5` is `-0,5`, `1234.5` is `1.234,5`, `1234.5678` is `1.234,5678`, `0.5` is `0,5`, and with length 8 `1.5` is `     1,5` (right-aligned). Standard formats 2 and 9 keep the point (`1234.5678`, `1234.5`). Every other standard format refuses through `crate::culture` (al-builtins `format.rs` `de_format`); every other value keeps its own path.",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-08 produced every literal above; the corpus probe in corpus PR 2093 (`SessionCultureDe.al`) pins them.",
    probe: "A corpus case run in a de-DE session: Format of the five Decimal values above in standard format 0, `1.5` with length 8, `1234.5678` in format 2 and `1234.5` in format 9, and a refused standard format.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["corpus-pr2093:\"LT Session Culture De\"/De_Format"],
        since: "2026-12-08",
    },
}
