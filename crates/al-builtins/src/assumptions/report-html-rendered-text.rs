ReportHtmlRenderedText => {
    id: "report-html-rendered-text",
    assumed: "A whole text read (InStream.Read(Text) without a length and its return value unused, BigText.Read) at position 0 of the Html placeholder of a Word layout report gives a text that holds only the mark of rendered content: known to be not empty, nothing else known (ADR-040 amendment 2026-11-12, Part A). A body that only moves through Text values, TextBuilder, BigText, Variants, collection values and UTF-8 streams never changes what the test can see; every other use of that text refuses, except TestField.Value() on a page or request page control, empty under HideValue and ten bullets under ExtendedDatatype = Masked (`pages/rendered_field.rs` says which controls; ADR-040 amendment P3), and Format(T, 0, 0|1|2|9), which gives the text itself (amendment P11). The byte length of what it was written to is the unknown size of report-pdf-placeholder.",
    tests: "al-runner issue 6924: the reporter's e-mail body tests save a Word layout report as Html through Report Selections.SaveReportAsHTML, read it with Email Item.GetBodyText and pass it to Email Message.Create (they pass on BC).",
    probe: "Corpus pull request 1362 (merged and in the pinned corpus), tests/al-language/reports/layouts-html-text/HtRenderedTextTests.al: Html_SaveAs_ReadWhole :101-155 (the read is whole, not empty, EOS after it), Html_Body_TextMoves :158-222 (Format, TextBuilder, StrSubstNo %1, Variant, List, Dictionary, BigText.GetSubText keep the text; T = known text No), Html_Body_StreamAndBlobRoundTrips :225-275 (UTF-8 stream and Blob field round trips keep it), FormatBigText_* :738-784. FieldValue_* (TestField.Value of plain, MultiLine and RichContent controls over a Text variable give the body unchanged). Probed on one local BC of the 28 series, minor 5, with a standalone app: the same holds for a control with any of the properties `pages/rendered_field.rs` lists, HideValue empties it and ExtendedDatatype = Masked shows ten bullets, for a short and a long body. On a request page the same holds for Caption, Editable, MultiLine, HideValue, ExtendedDatatype = Masked, Url and RichContent with MultiLine. The other properties of the list are served on a request page too: that is counted from their page cells and these, and was not measured on a request page. Corpus pull request 2706 (open), codeunit HT Shown Text Tests: ShownBody_ControlProperties_Unchanged, ShownBody_Masked_ShortAndLong, ShownBody_RequestPage. Corpus pull request 2706 (open): Html_Body_FormatWithNumber (Format with format number 0, 1, 2, 9).",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr2706:"HT Rendered Text Tests"/Html_Body_FormatWithNumber"#,
            r#"corpus-pr2706:"HT Shown Text Tests"/ShownBody_ControlProperties_Unchanged"#,
            r#"corpus-pr2706:"HT Shown Text Tests"/ShownBody_Masked_ShortAndLong"#,
            r#"corpus-pr2706:"HT Shown Text Tests"/ShownBody_RequestPage"#,
        ],
        since: "2026-11-12",
    },
}
