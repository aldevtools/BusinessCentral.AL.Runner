ReportDatasetControlCharacters => {
    id: "report-dataset-control-characters",
    assumed: "In a plain Xml stream save of a report dataset (Report.SaveAs or SaveAs on a report variable, empty parameters, no RecordRef): a TAB stays as it is in a column and in a label element. In a column over a Text value a CR, a LF and a CR LF are each written as CR LF, U+0001, U+0008, U+000B, U+000C and U+001F as a hexadecimal character reference, and U+007F and U+0085 as they are. Every other control character, an attribute value, a query file and every other save keep the refusal",
    tests: "No Microsoft test found.",
    probe: "W3ReportDataset.al Column_ControlCharacters, Column_LineBreaks, Captions_WithATab_StayRaw (corpus PR 3166, content ce1fa2c355), measured on the 28 series; the reporter's bytes on the 27 and 29 series agree.",
    awaiting: Awaiting {
        issues: &[12764],
        cases: &[r#"corpus-pr3166:"W3 Dataset Probe""#],
        since: "2026-12-31",
    },
}
