SessionCultureDeEvaluateCultureFree => {
    id: "session-culture-de-evaluate-culture-free",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), `Evaluate` into a Char, an Integer, a BigInteger or a Guid, and a DateFormula (the language path, which serves the corpus-pinned 1031 letters), keeps the existing path, whose texts no culture changes: `Evaluate(Char, 'A')` is `A`, `Evaluate(Integer, '123')` is 123, `Evaluate(BigInteger, '123')` is 123, `Evaluate(Guid, '11223344-5566-7788-99aa-bbccddeeff00')` is `{11223344-5566-7788-99AA-BBCCDDEEFF00}`. Every other `Evaluate` target and every other text of these four keeps its refusal (al-builtins `evaluate/session_culture.rs` `read`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-09 produced the cells; the corpus probe in corpus PR 2093 (`SessionCultureDe.al`) pins them.",
    probe: "A corpus case run in a de-DE session: Evaluate into a Char, an Integer, a BigInteger and a Guid, and a refused Decimal text.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["corpus-pr2093:\"LT Session Culture De\"/De_Evaluate_Culture_Free"],
        since: "2026-12-09",
    },
}
