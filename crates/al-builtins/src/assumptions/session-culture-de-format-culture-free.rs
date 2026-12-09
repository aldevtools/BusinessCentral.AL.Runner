SessionCultureDeFormatCultureFree => {
    id: "session-culture-de-format-culture-free",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), `Format` of a Text, a Code, a Char, a Guid, an Integer and a BigInteger keeps its en-US text, which no culture changes: `Format('abc')` is `abc`, `Format(1234)` and `Format(1234, 0, 9)` are `1234`, `Format(Guid '11223344-5566-7788-99aa-bbccddeeff00')` is `{11223344-5566-7788-99AA-BBCCDDEEFF00}`. An Enum or an Option is served through the language path (the culture sets `GlobalLanguage` to its LCID; the corpus pins the 1031 captions), which refuses a language the corpus does not pin. A KeyRef whose fields are culture-free and a DateFormula (the language path, pinned letters for 1031) keep their existing text. A Duration, a RecordId and every other type resolve through the en-US path where it writes a culture-free text or refuse. Every other standard and length keeps the path's own refusal (al-builtins `format.rs` `de_format`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-09 produced the cells; the corpus probe that pins them is still to be written.",
    probe: "A corpus case run in a de-DE session: Format of a Text, an Integer in formats 0 and 9, a Guid; an Enum and an Option caption in German; a refused Duration.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["no-open-probe:SessionCultureProbe"],
        since: "2026-12-09",
    },
}
