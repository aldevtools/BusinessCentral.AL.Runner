SessionCultureDeEvaluateErrorTexts => {
    id: "session-culture-de-evaluate-error-texts",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), an `Evaluate` into a Date of a date-shaped text with invalid values (`00.00.0000`) answers false with the German Date text as the last error (with the result used) or raises it (as a statement): the German Date text `Das Format Date „<text>“ stimmt nicht mit den Datumseinstellungen Ihres Geräts überein.\\Stellen Sie sicher, dass Tag, Monat und Jahr die richtige Reihenfolge aufweisen und das richtige Trennzeichen verwendet wird (z. b. - oder /). Alternativ können Sie das Format „jjjj-mm-tt“ verwenden.` (code Evaluate), an `Evaluate` into a Decimal of an invalid text answers false with `Der Wert „<text>“ kann nicht in Typ Decimal ausgewertet werden.` (the corpus-pinned template, corpus:\"LT P175 Eval Dec De\") or raises it as a statement, and an `Evaluate` into a DateTime of a date-shaped and time-shaped text with invalid values (`00.00.0000 00:00:00`) answers false with `Der Wert „<text>“ kann nicht in Typ DateTime ausgewertet werden.` as the last error (with the result used) or raises it (as a statement), code Evaluate. The texts are measured, not corpus-pinned. A date-shaped and time-shaped text whose date part does not resolve (`00.00.0000 00:00:00`) answers with the same German Date text and the full input as the last error (measured 2026-12-09: 301 characters; a valid date with a time part refuses, not measured). Every other form refuses through `crate::culture` (al-builtins `evaluate/session_culture.rs` `de_date`, `de_datetime`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-09 produced both texts (lengths 292 and 77); no corpus case pins them.",
    probe: "A corpus case run in a de-DE session: both error texts as a statement, with their code, and a refused form.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["corpus-pr2093:\"LT Session Culture De\"/De_Statement_Error_And_Substitution"],
        since: "2026-12-09",
    },
}
