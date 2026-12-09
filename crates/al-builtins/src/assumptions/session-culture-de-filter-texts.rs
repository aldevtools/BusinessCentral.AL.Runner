SessionCultureDeFilterTexts => {
    id: "session-culture-de-filter-texts",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), a filter on a Text, a Code, a Guid or an Option field has no culture effect: `SetFilter` of `ABC|DE` and `SetRange` of `ABC` read back from `GetFilter` as the stored text on a Text and on a Code field, a Guid filter reads back as its canonical `{...}` text and an Option filter as the option name (`SetFilter` `System` and `SetRange` 0 both read back `System`). Only `SetFilter`, `SetRange` and `GetFilter` of a field the operation names by number are served; every filter operation on a Date, DateTime, Time, Decimal, Integer, BigInteger or other typed field, and every operation that lists several fields (GetFilters, GetView, CopyFilter, CopyFilters, SetRecFilter, SetView), refuses through `crate::culture` (al-vm `ctx.rs` `culture_filter_refusal`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-09 produced the cells on a Text, on a Code, on a Guid and on an Option field; the corpus probe that pins them is still to be written.",
    probe: "A corpus case run in a de-DE session: SetFilter `ABC|DE` and SetRange `ABC` on a Text and on a Code field, each read back with GetFilter, a Guid SetRange and SetFilter read back as the canonical `{...}` text, an Option SetFilter `System` and SetRange 0 read back `System`, and a refused Decimal or Date filter.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["no-open-probe:SessionCultureProbe"],
        since: "2026-12-09",
    },
}
