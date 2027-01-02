ReportWordPdfRecordRefCrlf => {
    id: "report-word-pdf-recordref-crlf",
    assumed: "Numeric Report.SaveAs to a PDF stream with empty parameters and a single integer key RecordRef accepts CRLF between nonempty lines in the only plain column of a legacy Word report. The sole item rebuilds the unbounded global Text in its own OnAfterGetRecord from literals and a Text[2] character pair, with an optional append or numbered loop. OnPostReport guards against empty output.",
    tests: "RPT Breaks Link Tests checks the PDF signature with neutral and bound layouts, one, two and ten pairs, a long line, statement calls and both TryFunction forms.",
    probe: "Pin the single-item legacy Word PDF cases including the bound column and caller forms.",
    awaiting: Awaiting {
        issues: &[10560],
        cases: &[
            r#"corpus-pr2087:"RPT Breaks Link Tests"/SavePdf_RecordRef_ComputedTextWithCrLf"#,
            r#"corpus-pr2087:"RPT Breaks Link Tests"/SavePdf_RecordRef_ComputedTextWithRepeatedCrLf"#,
            r#"corpus-pr3066:"RPT Breaks Link Tests"/SavePdf_RecordRef_CrLfManyPairs"#,
            r#"corpus-pr3066:"RPT Breaks Link Tests"/SavePdf_RecordRef_CrLfBoundColumn"#,
            r#"corpus-pr3066:"RPT Breaks Link Tests"/SavePdf_RecordRef_CrLfStatement"#,
            r#"corpus-pr3066:"RPT Breaks Link Tests"/SavePdf_RecordRef_CrLfTryUsed"#,
            r#"corpus-pr3066:"RPT Breaks Link Tests"/SavePdf_RecordRef_CrLfTryUnused"#,
        ],
        since: "2026-12-09",
    },
}
