LatinAccentOrder => {
    id: "latin-accent-order",
    assumed: "The database's order of accented letters (al-builtins `collation`, the table `ACCENTED`): a letter with an accent sorts next to its base letter, and the accents of one letter in this order: `áàâäãå`, `ćčç`, `đð`, `éèêë`, `íìîï`, `ł`, `ñ`, `óòôöõø`, `š`, `úùûü`, `ýÿ`, `ž`, the small letter before the capital one. It decides the key order of Code and Text (`text_key_order`), a range or a comparison filter on Code and Text (`code_filter_order`) and the order of a query (`compare_query`), which is the key order for punctuation too (`AB` before `A-B`) and in which two spellings of `ß`, `Æ` or `Œ` tie; marked only where the answer without this table differs. `Å`, `É`, `Ñ`, `Ö`, `Ø`, `ß`, `Æ` and `Œ` are pinned. A temporary record uses the same order. A Code filter value without `*` or `?` keeps `ß` (it does not become `SS`). Not covered, main's answer: a Code filter pattern with `ß`, which reads as `SS`; `Þ` and the dotless `ı`, which follow every letter in a stored and in a temporary record. Not covered, refused: in the order of a query any other letter outside ASCII; a query that groups two texts that differ only in the spelling of `ß`, `Æ` or `Œ`; the AL operators `<` and `>` on two accents of one letter.",
    tests: "No Microsoft test. An outside report (al-runner issue 12244) measured 31 values and 24 filters on two BC versions, with the same rows for a Code in the primary key, a Code and a Text in a secondary key, lookup FlowFields and temporary records.",
    probe: "Corpus PR 3114 (open), tests/al-language/record/filters/FilterCollationLetters.al and FilterCollationPaths.al: every letter of the table in the keys and filters of Code and Text, and the values of al-runner issue 12244 through a query, report, XmlPort, page and FlowField.",
    awaiting: Awaiting {
        issues: &[12244],
        cases: &[r#"corpus-pr3114:"Filter Collation Letters""#, r#"corpus-pr3114:"Filter Collation Paths""#, r#"corpus-pr3114:"Filter Collation Pairs""#],
        since: "2026-12-30",
    },
}
