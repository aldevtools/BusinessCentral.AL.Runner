SessionCultureDeEvaluateTemporal => {
    id: "session-culture-de-evaluate-temporal",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), `Evaluate` into a Date reads `31.12.2024`, `31-12-2024`, `2024-12-31`, `12/31/2024` and `31/12/2024` as 2024-12-31; the dotted two-digit-year forms `01.10.22` and `1.10.22` as 2022-10-01, `1.1.22` as 2022-01-01 and `01.10.2` as 2002-10-01, with the year pivoting at 50 (`01.10.49` is 2049-10-01, `01.10.50` is 1950-10-01, `01.10.00` is 2000-10-01, `01.10.99` is 1999-10-01), and a dotted two-digit-year text with an invalid value (`31.02.22`) reads the measured German Date error text, while the measured two-digit-year dash and slash forms (`01-10-22`, `01/10/22`) and a three-digit year (`01.10.022`) are not served and refuse; a slash date whose day and month are both at most 12 is ambiguous and refuses, and every other form (including the measured errors `T`, `W` and `C12/31/24`, whose German text no corpus case pins) refuses. Into a Time it reads `09:05:07`, `9:5:7` and `090507` as 09:05:07. Into a DateTime it reads `31.12.2024 09:05:07` and `12/31/2024 09:05:07` as 2024-12-31 09:05:07. Every other form refuses through `crate::culture` (al-builtins `evaluate/session_culture.rs` `de_date`, `de_time`, `de_datetime`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-08, the dotted two-digit-year cells on 2026-12-12, produced every literal above; the corpus probe in corpus PR 2093 (`SessionCultureDe.al`) pins them.",
    probe: "A corpus case run in a de-DE session: each Date, Time and DateTime text above, the ambiguous slash date, the three measured errors, the dotted two-digit-year cells with their pivot, and a refused form of each, including the two-digit-year dash and slash forms and a three-digit year.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["corpus-pr2093:\"LT Session Culture De\"/De_Evaluate"],
        since: "2026-12-08",
    },
}
