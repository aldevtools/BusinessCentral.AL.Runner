SessionCultureDeFormatString => {
    id: "session-culture-de-format-string",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), the format-string overload of `Format` serves two measured cells: an undefined Date with `<day,2><month,2><year4>` gives 8 spaces with length 8 and the empty text with length 0; a Decimal with `<Precision,1:1><Sign><Integer,5><Filler Character,0><Decimals>` gives `00013,6`, with `<Precision,3:3><Sign><Integer,2><Filler Character,0><Decimals>` gives `03,052` and with `<Integer,4><Filler Character,0><Decimals>` gives `0013,5671`; the customer file's cells `3.5` with `<Sign><Integer,5><Filler Character,0>` give `00003`, `3.05167` with `<Precision,3:3><Decimals>` gives `,052`, `13.5671` with `<Precision,0:0><Sign><Integer,4><Filler Character,0><Decimals>` gives `0014`, `<@4,0@>` gives `0014`, `<@5,1@>` gives `00013,6` and `<@5,2@>` gives `00013,57`, the `<@,0@>` expansion `<Precision,0:0><Sign><Integer><Decimals>` (a bare `<Integer>` writes the integer part unpadded) gives `3` for `2.5` and `2.5116`, and an empty string means `<Standard Format,0>`. A bare `<Integer>` without `<Decimals>` or with `<Filler Character,0>` refuses. A `<Precision,a:b>` whose two numbers differ refuses. The explicit date-code families are culture-free and served: `<Day,2><Month,2><Year><Closing>` and `<Closing><Year><Month,2><Day,2>` on 1 February 2001 give `010201`; a template with another code or text refuses. Every other format string, value and length refuses through `crate::culture` (al-builtins `formatstr.rs` `format_with_field_places`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-09 produced all four cells; the corpus probe that pins them is still to be written.",
    probe: "A corpus case run in a de-DE session: the two cells above and a refused format string.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["no-open-probe:SessionCultureProbe"],
        since: "2026-12-09",
    },
}
