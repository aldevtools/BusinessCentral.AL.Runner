SessionCultureDeFormatOther => {
    id: "session-culture-de-format-other",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), `Format` of a Time writes `09:05:07` in standard formats 0 and 9, `090507T` in 2, and `09:05` with length 5; of a DateTime it writes `05.03.24 09:05` in 0 and 2 and the stored time as `2024-03-05T09:05:07Z` in 9 (the measured service tier wrote its local hour before the Z; the runtime's time model is UTC, ADR-045); of a Boolean it writes the session language's word in standards 0 and 1 (`Ja`, `Nein`), truncated to the length (`J` with length 1), `1` and `0` in standard 2 and `true` and `false` in standard 9 (measured 2026-12-10); and of a closing Date it writes `U05.03.24` in standard format 0. An unassigned Time (`0T`) and an unassigned DateTime (`0DT`) write the empty text in standards 0, 2 and 9, and an unassigned Time with length 5 five spaces (measured 2026-12-12). Every other standard format and length of these values refuses through `crate::culture` (al-builtins `format.rs` `de_format`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-08 produced every literal above (the DateTime's hour is its local clock), and on 2026-12-12 the unassigned Time and DateTime cells; the corpus probe in corpus PR 2093 (`SessionCultureDe.al`) pins them.",
    probe: "A corpus case run in a de-DE session: Format of a Time, a DateTime, a Boolean and a closing Date in the standard formats above, the unassigned Time and DateTime cells, and the refused shapes.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["corpus-pr2093:\"LT Session Culture De\"/De_Format"],
        since: "2026-12-09",
    },
}
