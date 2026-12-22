SessionCultureDeDatetimeFilters => {
    id: "session-culture-de-datetime-filters",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), a DateTime filter text has the form `dd.MM.yy HH:mm`: `SetRange` of a DateTime value reads back `GetFilter` = `01.04.26 00:00`; `SetFilter` of `01.04.2026` reads back `01.04.26 00:00..01.04.26 23:59:59` (a date alone covers the whole day); `SetFilter` of `01.04.2026 12:00:00` reads back `01.04.26 12:00`; `SetFilter` of `01.04.2026..02.04.2026` reads back `01.04.26 00:00..02.04.26 23:59:59`. Only this form and the date-alone form are served on a DateTime field (al-builtins `filter.rs` `de_date_day`, `de_datetime_filter_text`); a dotted date with a month 1 to 12, a year in range and a day 1 to 31 the month lacks (`31.02.2026`, `29.02.2026` in a common year, `31.04.2026`, `29.02.2025`) raises the pinned German date-format error (code Filter:CSide) and keeps the filter that was set, while a valid leap day serves; an out-of-range calendar value (`32.01.2026`, `00.01.2026`, `01.13.2026`, `01.00.2026`, a year below 1000) refuses; a clock part must be digits only (`-1`, `+5` refuse); every other date/time text form refuses, and every other typed field's and every multi-field filter operation keeps its refusal.",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-09 produced all four cells; the corpus probe in corpus PR 2093 (`SessionCultureDe.al`) pins them.",
    probe: "A corpus case run in a de-DE session: SetRange of a DateTime value, SetFilter of a date alone, of a date with a clock and of a date range, each read back with GetFilter, and a refused form.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["corpus-pr2093:\"LT Session Culture De\"/De_DateTime_And_Integer_Filters"],
        since: "2026-12-09",
    },
}
