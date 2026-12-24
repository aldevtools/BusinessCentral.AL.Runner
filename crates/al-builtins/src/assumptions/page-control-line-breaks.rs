PageControlLineBreaks => {
    id: "page-control-line-breaks",
    assumed: "TestField.Value() of a field that is not MultiLine, over a page variable of an unbounded Text, shows each run of adjacent CR and LF characters as one space: LF alone, CR alone, several in a row, and at the start or end of the text.",
    tests: "al-runner issue 6924: the reporter's e-mail editor tests read a body field on a page. A local BC of the 28 series, minor 5, showed these cells with a standalone app.",
    probe: "Corpus pull request 2706 (branch probe-page-line-breaks, commit 55afcfc1, open), datatypes/report/saveas/HTRenderedTextTests.Codeunit.al: FieldValue_LineBreakRunsInPlainField. Pinned already for one CR LF between two characters: FieldValue_LongTextWithBreaksAndMarkup.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2706:"HT Rendered Text Tests"/FieldValue_LineBreakRunsInPlainField"#],
        since: "2026-12-24",
    },
}
