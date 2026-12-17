RecordRefKeyIndexOrder => {
    id: "recordref-key-index-order",
    assumed: "RecordRef.KeyIndex(n) on a table with keys of several table extensions of one app numbers the keys of the table first, then those of its extensions by their file and then by their place in it, the keys of one extension as declared, and $systemId last. The files go by the rule of `recordref-field-index-order`: the whole path as one string, the letters as capitals, by the codes of the characters. CurrentKeyIndex uses the same numbers, to select a key and to tell the current one; on a table without extensions both number the keys alike (codeunit \"Probe RecordRef Key Index\" of the corpus), and no cell reads it with several extensions. Marked when this rule gives another key or another number than the order of the program, the files by the bytes of their paths. With table extensions of two or more apps the order of the program stays, and nothing is assumed. The rows of the virtual table Key keep the order of the program too.",
    tests: "Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2338 (open, not yet pinned), table-objects/extensions/extension-list-order/ExtensionListOrder.al, measured by that PR's CI: Keys_OneFile (three extensions in one file, one of them with two keys: first key fields 1, 2, 59559, 59558, 59557, 59560, 2000000000, by place and not by id, name or field number) and Keys_Files (alpha.al, Beta.al, gamma.al: 1, 59563, 59561, 59562, 2000000000). Al-runner issue 10886.",
    probe: "Pin corpus PR 2338 with the next corpus bump. Still to measure: CurrentKeyIndex and the virtual table Key with keys of several extensions; table extensions of two or more apps, which need the cross-app fixtures of the corpus.",
    awaiting: Awaiting {
        issues: &[10886],
        cases: &[r#"corpus-pr2338:"LT XLO List Order Tests""#],
        since: "2026-12-16",
    },
}
