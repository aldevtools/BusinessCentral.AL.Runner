SessionCultureDeEvaluateDecimal => {
    id: "session-culture-de-evaluate-decimal",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), `Evaluate` into a Decimal with format number 0 reads `-0,5` as -0.5, `0,5` as 0.5, `12,5` as 12.5, `125` as 125, `1.234,5` as 1234.5 (the point is the group separator and is dropped), `1,5e3` as 1500, `+0,5` as 0.5, `0.5` as 5 and `-0.5` as -5. `1,5.5` is the measured error: with the result used it is false, and as a statement it raises the German Decimal text the corpus pins (corpus:\"LT P175 Eval Dec De\"/P175_De_StatementErrorText). A number of ASCII digits with an optional sign (`125`, the measured cell `125`) reads as everywhere and carries this entry. The malformed text `1,5.5` is the one measured error cell; every other malformed or decimal text, including another digit-run width across the three digit runs (`1,55.5`, `1,55555.5`, `12,5.5`, `12345,5.5`, `1,5.55`, `1,5.55555`), refuses through `crate::culture`; an Integer, a BigInteger, a Char and a Guid take their en-US paths (assumption `session-culture-de-evaluate-culture-free`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-08 (service tier, company Vertrieb, session language and profile locale 1031) produced every literal above; the corpus probe in corpus PR 2093 (`SessionCultureDe.al`) pins them.",
    probe: "A corpus case run in a de-DE session: the nine Decimal texts above with format number 0, `1,5.5` as a statement and with the result used, the digit-run matrix `1,5.5`, `1,55.5`, `1,55555.5`, `12,5.5`, `12345,5.5`, `1,5.55` and `1,5.55555` each as a statement, with the result used and in a Decimal SetFilter, and the refused forms (`12.5pt`, `$5`, the empty text, blanks), plus the culture-free digits and the Integer/BigInteger shapes.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &[
            "corpus-pr2093:\"LT Session Culture De\"/De_Evaluate",
            "corpus-pr2093:\"LT Session Culture De\"/De_Evaluate_Decimal_Malformed_Matrix",
        ],
        since: "2026-12-08",
    },
}
