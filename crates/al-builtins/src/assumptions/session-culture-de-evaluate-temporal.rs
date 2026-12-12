SessionCultureDeEvaluateTemporal => {
    id: "session-culture-de-evaluate-temporal",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), `Evaluate` into a Date reads `31.12.2024`, `31-12-2024`, `2024-12-31`, `12/31/2024` and `31/12/2024` as 2024-12-31; a slash date whose day and month are both at most 12 is ambiguous and refuses, and every other form (including the measured errors `T`, `W` and `C12/31/24`, whose German text no corpus case pins) refuses. Into a Time it reads `09:05:07`, `9:5:7` and `090507` as 09:05:07. Into a DateTime it reads `31.12.2024 09:05:07` and `12/31/2024 09:05:07` as 2024-12-31 09:05:07. Every other form refuses through `crate::culture` (al-builtins `evaluate/session_culture.rs` `de_date`, `de_time`, `de_datetime`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-08 produced every literal above; the corpus probe that pins them is still to be written.",
    probe: "A corpus case run in a de-DE session: each Date, Time and DateTime text above, the ambiguous slash date, the three measured errors, and a refused form of each.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["corpus-pr2093:\"SessionCultureDe\"/De_Evaluate"],
        since: "2026-12-08",
    },
}
