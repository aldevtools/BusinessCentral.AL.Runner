ReportWordPdfRecordRefCrlf => {
    id: "report-word-pdf-recordref-crlf",
    assumed: "Static Report.SaveAs to Pdf with empty parameters and a RecordRef accepts CRLF pairs between nonempty lines in the report's own global Text column for a legacy Word layout.",
    tests: "RPT Breaks Link Tests SavePdf_RecordRef_ComputedTextWithCrLf and SavePdf_RecordRef_ComputedTextWithRepeatedCrLf observe the PDF signature on native BC.",
    probe: "Pin the legacy Word PDF stream save with the report's own global Text and complete CRLF pairs.",
    awaiting: Awaiting {
        issues: &[10560],
        cases: &[
            r#"corpus-pr2087:"RPT Breaks Link Tests"/SavePdf_RecordRef_ComputedTextWithCrLf"#,
            r#"corpus-pr2087:"RPT Breaks Link Tests"/SavePdf_RecordRef_ComputedTextWithRepeatedCrLf"#,
        ],
        since: "2026-12-09",
    },
}
