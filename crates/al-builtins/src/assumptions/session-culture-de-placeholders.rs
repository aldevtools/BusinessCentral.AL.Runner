SessionCultureDePlaceholders => {
    id: "session-culture-de-placeholders",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), a `StrSubstNo` or `Error` placeholder of a Text or a Code is its text: `StrSubstNo('%1.%2', 'NS', 'Nop')` gives `NS.Nop`. A placeholder of a Decimal, a Date, a Time or a DateTime takes the measured `Format(value, 0, 0)` cell (`StrSubstNo('%1', 13.5671)` gives `13,5671`, `StrSubstNo('%1', DMY2Date(5,3,2024))` gives `05.03.24`, `StrSubstNo('%1', 090507T)` gives `09:05:07`). Every placeholder of another value refuses through `crate::culture` (al-builtins `native/messages.rs` `placeholder_text`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-09 produced both cells; the corpus probe that pins them is still to be written.",
    probe: "A corpus case run in a de-DE session: StrSubstNo with two Text placeholders, with a Decimal placeholder, and a refused Date placeholder.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["corpus-pr2093:\"SessionCultureDe\"/De_Placeholders"],
        since: "2026-12-09",
    },
}
