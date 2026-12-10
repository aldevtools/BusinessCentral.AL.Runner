SessionCultureDeFormatCultureFree => {
    id: "session-culture-de-format-culture-free",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), `Format` of a Text, a Code, a Char and a Guid keeps its en-US text, which no culture changes: `Format('abc')` is `abc`, `Format(Guid '11223344-5566-7788-99aa-bbccddeeff00')` is `{11223344-5566-7788-99AA-BBCCDDEEFF00}`. An Integer and a BigInteger keep that text in standard formats 0 and 9 (`Format(1234)` and `Format(1234, 0, 9)` are `1234`; the test framework's runner formats codeunit ids with `Format(id, 0, 9)`); standards 1 to 8 refuse, because no probe measured one under a session culture (review round 2). An Enum or an Option is served through the language path (the culture sets `GlobalLanguage` to its LCID; the corpus pins the 1031 captions), which refuses a language the corpus does not pin. A KeyRef whose fields are culture-free and a DateFormula (the language path, pinned letters for 1031) keep their existing text; the DateFormula cells measured on 2026-12-09 in standard format 0 are `6W`, `3M`, `1W`, `0W` and `+1W` unchanged, `14D` as `14T`, `10WD` as `10WT`, `2Q` as `2Q`, `4Y` as `4J`, `3M+2D` as `3M+2T`, `CW` as `LW`, `Q3` as `Q3`, `CM+1M` as `LM+1M` and `M3-15D` as `M3-15T` (al-builtins `date_formula_language.rs` `reported_format_zero`), and another formula keeps that path's refusal. A Duration, a RecordId and every other type resolve through the en-US path where it writes a culture-free text or refuse. Every other standard and length keeps the path's own refusal (al-builtins `format.rs` `de_format`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-09 produced the cells; the corpus probe that pins them is still to be written.",
    probe: "A corpus case run in a de-DE session: Format of a Text, an Integer in formats 0 and 9, a Guid; an Enum and an Option caption in German; a refused Duration.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["no-open-probe:SessionCultureProbe"],
        since: "2026-12-09",
    },
}
