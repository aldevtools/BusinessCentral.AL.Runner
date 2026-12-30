LatinAccentOrder => {
    id: "latin-accent-order",
    assumed: "Two answers of al-builtins `collation`. (1) Where two texts differ first in the accent of one letter, `á` comes before `à`, in any case, in the key order of Code and Text (`accent_rank`) and in the order of a query (`compare_query`); a query also orders `à`, `ä` and `å` in this order, and `ö` before `ø`. (2) A range or a comparison filter on a Code field against a Code value places `Ä`, `Á` and `À` as the letter `A` with an accent, as the key order does (`code_filter_order`); marked only where that differs from the code point order. Not covered, main's answer: a Code filter where a text holds any other letter outside ASCII than these and `Å`, `É`, `Ñ`, `Ö`, `Ø` and `ß`, which are pinned; the order of other pairs of accents in a key. Not covered, refused: other pairs of accents in the order of a query; the AL operators `<` and `>` on two accents of one letter.",
    tests: "No Microsoft test. An outside report (al-runner issue 12244) measured 31 values and 24 filters on two BC versions, 27.5 and 29.2, with the same rows for a Code in the primary key, a Code and a Text in a secondary key, lookup FlowFields and temporary records.",
    probe: "Not opened yet: the matrix of al-runner issue 12244 as corpus tests, with the small letters `á` and `à`.",
    awaiting: Awaiting {
        issues: &[12244],
        cases: &[],
        since: "2026-12-30",
    },
}
