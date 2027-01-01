ReportDatasetControlCharacters => {
    id: "report-dataset-control-characters",
    assumed: "In a plain Xml stream save of a report dataset (Report.SaveAs or SaveAs on a report variable, empty parameters, no RecordRef): a TAB stays as it is in a column, the column of an Option field with its caption included, and in a label element. In a column over a Text or a Code value a CR, a LF and a CR LF are each written as CR LF and U+0001 as a hexadecimal character reference. Over a Text value U+0008, U+000B, U+000C and U+001F are hexadecimal character references too, and U+007F and U+0085 stay as they are. Every other control character, a line break in a caption, the caption of an OptionCaptionML column, an attribute value, a query file and every other save keep the refusal",
    tests: "No Microsoft test found.",
    probe: "W3ReportDataset.al Column_ControlCharacters, Column_LineBreaks, Captions_WithATab_StayRaw (corpus PR 3166, content ce1fa2c355), Column_Code_WithATab, Column_Code_LineBreaksAndControlCharacter and Captions_OptionFieldColumn_WithATab (corpus PR 3184), measured on the 28 series; the reporter's bytes on the 27 and 29 series agree.",
    awaiting: Awaiting {
        issues: &[12764],
        cases: &[
            r#"corpus-pr3166:"W3 Dataset Probe"/Column_ControlCharacters"#,
            r#"corpus-pr3166:"W3 Dataset Probe"/Column_LineBreaks"#,
            r#"corpus-pr3166:"W3 Dataset Probe"/Captions_WithATab_StayRaw"#,
            r#"corpus-pr3184:"W3 Dataset Probe"/Column_Code_WithATab"#,
            r#"corpus-pr3184:"W3 Dataset Probe"/Column_Code_LineBreaksAndControlCharacter"#,
            r#"corpus-pr3184:"W3 Dataset Probe"/Captions_OptionFieldColumn_WithATab"#,
        ],
        since: "2026-12-31",
    },
}
