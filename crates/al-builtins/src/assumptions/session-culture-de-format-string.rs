SessionCultureDeFormatString => {
    id: "session-culture-de-format-string",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), the format-string overload of `Format` serves two measured cells: an undefined Date with `<day,2><month,2><year4>` gives 8 spaces with length 8 and the empty text with length 0; a Decimal with `<Precision,1:1><Sign><Integer,5><Filler Character,0><Decimals>` gives `00013,6`, with `<Precision,3:3><Sign><Integer,2><Filler Character,0><Decimals>` gives `03,052` and with `<Integer,4><Filler Character,0><Decimals>` gives `0013,5671`. Every other format string, value and length refuses through `crate::culture` (al-builtins `formatstr.rs` `format_with_field_places`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-09 produced all four cells; the corpus probe that pins them is still to be written.",
    probe: "A corpus case run in a de-DE session: the two cells above and a refused format string.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["no-open-probe:SessionCultureProbe"],
        since: "2026-12-09",
    },
}
