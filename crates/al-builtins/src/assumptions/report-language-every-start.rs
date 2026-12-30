ReportLanguageEveryStart => {
    id: "report-language-every-start",
    assumed: "Session en-US. CurrReport.Language set to 1031, 2057 or 3079 with no FormatRegion holds for Format inside a report started by SaveAs (Xml or Pdf), in OnInitReport, and inside one started by Execute (composed from the 2067 Execute cell, not measured for these three). A SaveAs Xml dataset in 2057 or 3079 without a region is written with the language's culture (en-GB, de-AT) on the data items and formatRegion en-US. Month and weekday names are served only for the dates measured. Not served, and keeping the earlier answer: GlobalLanguage set to the same language inside the report, FormatRegion en-US set after the language, SaveAs Word, Excel and Html, a request page, a Labels block, other languages and session languages.",
    tests: "No Microsoft test: an outside reporter's report prints per document in the customer's language (issue 8094). Corpus PR 3091 (aldevtools/BusinessCentral.AL.Language.Tests), codeunit \"Test Report Language Scope\"; corpus PR 2444, the RLN_Alone tests of codeunit \"LT RLN Tests\".",
    probe: "Corpus PR 3091 (open): codeunit \"Test Report Language Scope\". Corpus PR 2444 (merged, not in the pinned corpus): codeunit \"LT RLN Tests\", the RLN_Alone tests.",
    awaiting: Awaiting {
        issues: &[8094],
        cases: &[
            r#"corpus-pr3091:"Test Report Language Scope""#,
            r#"corpus-pr2444:"LT RLN Tests"/RLN_AloneSaveAs_OnPreReport_Language1033"#,
        ],
        since: "2026-12-30",
    },
}
