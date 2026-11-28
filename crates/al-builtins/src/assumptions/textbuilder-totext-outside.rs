TextbuilderTotextOutside => {
    id: "textbuilder-totext-outside",
    assumed: "`TextBuilder.ToText(StartIndex, Count)` on a builder that holds six UTF-16 code units, none of them half of a surrogate pair, answers for three ranges outside the text: `ToText(2, 9)` the text from the second character (five characters), `ToText(-1, 1)` the first character, `ToText(9, 1)` the empty text. Every other range outside the text, and these ranges on a builder of another length or with a surrogate half, keep the answer of before (a value every read of which is refused).",
    tests: "No Microsoft test. An outside reporter measured the three calls on a W1 BC after `TB.Append('abcdef')`, each in its own cell (al-runner issue 8202, the repro in its body).",
    probe: "Not written yet: a corpus probe with the three cells of al-runner issue 8202, plus ranges that separate the rules (a start of 0 with a count past the end, a start of -1 with a count of 2, a start one past the end, a count past the end on a longer text).",
    awaiting: Awaiting {
        issues: &[8202],
        files: &["tests/al-language/text/textbuilder-bigtext/TxCTextBuilderToTextOutside.al"],
        since: "2026-11-28",
    },
}
