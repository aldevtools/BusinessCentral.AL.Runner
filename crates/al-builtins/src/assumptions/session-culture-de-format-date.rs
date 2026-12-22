SessionCultureDeFormatDate => {
    id: "session-culture-de-format-date",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), `Format` of 5 March 2024 writes `05.03.24` in the standard formats 0 and 1, `050324D` in 2, `24.03.05` in 3, `5. März 2024` in 4 and `240305` in 6 and `2024-03-05` in 9, and `  05.03.24` with length 10 (right-aligned). The month name of 4 follows the session language and is served for German (1031) only. Standard format 7 refuses: the corpus pins `März` for language 1031 (corpus:\"LT AX Language Formats\"/Months_Format7_German) and the de-DE measurement gives `Mrz`, so the two evidences disagree. An unassigned Date (`0D`) in standard format 0 writes the empty text with length 0 and eight spaces with length 8, and in standard format 9 the empty text (measured 2026-12-09); an unassigned date in any other standard or length, a closing date, standard format 5, another language and a Date in any other form refuse through `crate::culture` (al-builtins `format.rs` `de_date_text`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-08 produced every literal above; the corpus probe in corpus PR 2093 (`SessionCultureDe.al`) pins them.",
    probe: "A corpus case run in a de-DE session: Format of 5 March 2024 in the standard formats 0 to 9 and with length 10, in the session's German language, and the refused shapes.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["corpus-pr2093:\"LT Session Culture De\"/De_Format"],
        since: "2026-12-08",
    },
}
