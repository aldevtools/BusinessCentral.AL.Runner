XliffIrregularBody => {
    id: "xliff-irregular-body",
    assumed: "A translation file with a form in its body that the generated file of an app lacks. Flagged is every read that consults such a file of the language in force (the file of an extension's app without a unit for the text does not count as consulted for an enum value or a field caption that the extension leaves alone, nor, where the app of the enum or table ships no file of the language, for a value it adds or a field caption it modifies; an `Evaluate` into an enum is flagged where such a file decides the caption that gives the answer or where the text is rejected, not where an ordinal or a member name gives it), a read that takes a text other than the source from such an en-US file, and a page or table caption that is served because such an en-US file has no unit for it. (1) only the first `<file>` element is read, also when it is self-closed, whatever the language of a later one, or without one; (2) of the units with one id, the first that gives a text stands: a unit without a `<target>`, with an empty one or with `translate=\"no\"` is passed over; (3) in a `<target>` with `<g>`, `<x>` or a comment, the text outside these is cut at each of them and the last piece that is not all white space is the target, with none the unit gives no text; CDATA and the text around it are one piece. Another element inside a `<target>` is not served; (4) of the `<target>` elements of one unit only the first is read, also when it is self-closed or gives no text, and a `<target>` inside `<alt-trans>` is not read. A file whose only such form is a passed-over `<target>` without a text, or an `<alt-trans>` without a target text, is not flagged. BC's compiler refuses a unit without an id",
    tests: "No Microsoft test found.",
    probe: "TlIrregularFiles.al (corpus PR 2733). Measured with standalone apps on the 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr2733:"TlIrregular Files"/RepeatedId_FirstWithText"#,
            r#"corpus-pr2733:"TlIrregular Files"/MarkupInTarget_LastPiece"#,
            r#"corpus-pr2733:"TlIrregular Files"/SecondFile_NotRead"#,
            r#"corpus-pr2733:"TlIrregular Files"/TargetsOfOneUnit_FirstRead"#,
            r#"corpus-pr2733:"TlIrregular Files"/SelfClosedFile_NothingAfter"#,
        ],
        since: "2026-12-25",
    },
}
