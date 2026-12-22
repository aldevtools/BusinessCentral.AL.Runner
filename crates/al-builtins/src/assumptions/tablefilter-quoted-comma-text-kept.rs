TablefilterQuotedCommaTextKept => {
    id: "tablefilter-quoted-comma-text-kept",
    assumed: "Evaluate into a TableFilter keeps a Text value in double quotes that holds a comma, `\"A,B\"`, as written, so Format gives `Text Field=\"A,B\"` back (TableFilterBlankAndQuoted.al:116), and stores one word of letters and digits in double quotes, `\"A\"`, without them (:117, `Text Field=A`). Pinned besides: the stored `\"A,B\"` fed to the Base Application page Table Filter and FieldRef.SetFilter selects the row whose text is `A,B` (corpus:\"LT R6951 Tests\"/TableFilter_Evaluate_QuotedTextComma_SelectsLiteralCommaRow). Other quoted Text values keep the result they had before this entry.",
    tests: "No Microsoft test: SShadowS's real-BC reading in al-runner issue 9625; al-runner issue 7188 (the reporter's real-BC run of corpus:\"LT R6951 Tests\"/TableFilter_Evaluate_QuotedTextComma_SelectsLiteralCommaRow).",
    probe: "Corpus PR 1947, format-evaluate/tablefilter-neutral/TableFilterBlankAndQuoted.al (codeunit \"TFQ Blank Quoted Tests\"): local BC of each supported major as a standalone app, then the corpus case in corpus CI; the values match SShadowS's real-BC reading in al-runner issue 9625. Cells: TableFilter_Text_DoubleQuotes (:111-121).",
    awaiting: Awaiting {
        issues: &[7188, 9625],
        cases: &[
            r#"corpus-pr1947:"TFQ Blank Quoted Tests"/TableFilter_Text_DoubleQuotes"#,
        ],
        since: "2026-12-04",
    },
}
