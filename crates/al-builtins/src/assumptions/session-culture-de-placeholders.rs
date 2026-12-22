SessionCultureDePlaceholders => {
    id: "session-culture-de-placeholders",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), a `StrSubstNo` or `Error` placeholder of a Text or a Code is its text: `StrSubstNo('%1.%2', 'NS', 'Nop')` gives `NS.Nop`. A placeholder of a Decimal, a Date, a Time or a DateTime takes the measured `Format(value, 0, 0)` cell (`StrSubstNo('%1', 13.5671)` gives `13,5671`, `StrSubstNo('%1', DMY2Date(5,3,2024))` gives `05.03.24`, `StrSubstNo('%1', 090507T)` gives `09:05:07`). An Integer, a BigInteger, a Char and a Guid take the measured en-US text of `Format(value, 0, 0)` (measured 2026-12-12: `StrSubstNo('%1', 10000)` gives `10000`, `StrSubstNo('##1##', 10000)` gives `10000` and `StrSubstNo('#1', 10000)` gives `**` at width 2, a BigInteger 10000 gives `10000`, a Char 65 gives `A`, and a Guid gives `{11223344-5566-7788-99AA-BBCCDDEEFF00}`, with `StrSubstNo('#1#', Guid)` giving `***` at width 3). A hash field (`#n`) was measured only for a Text, a Code, an Integer and a Guid: a hash field of a BigInteger, a Char, a Decimal, a Date, a Time or a DateTime refuses, as does every placeholder of another value, through `crate::culture`; a served cell carries `SessionCultureDePlaceholders` as well as any `Format` assumption (al-builtins `native/messages.rs` `placeholder_text`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-09 (Text, Code, Decimal, Date, Time, DateTime) and on 2026-12-12 (Integer, BigInteger, Char, Guid, with percent and hash placeholders) produced every cell; the corpus probe in corpus PR 2093 (`SessionCultureDe.al`) pins them.",
    probe: "A corpus case run in a de-DE session: StrSubstNo with two Text placeholders, a Decimal, a Date, an Integer and a BigInteger placeholder, a Char and a Guid with percent and hash placeholders, and a refused value.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["corpus-pr2093:\"LT Session Culture De\"/De_Placeholders"],
        since: "2026-12-09",
    },
}
