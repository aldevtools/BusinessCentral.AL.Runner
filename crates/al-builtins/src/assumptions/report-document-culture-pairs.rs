ReportDocumentCulturePairs => {
    id: "report-document-culture-pairs",
    assumed: "A report started by Run or RunModal that sets CurrReport.Language and then CurrReport.FormatRegion as one of the pairs 1033 or 1043 with nl-BE, 2060 or 2067 with nl-BE or fr-BE, 1036 with fr-BE, 2055 with de-CH and 4108 with fr-CH keeps the region, also when a later trigger changes only the language and the two are still one of the pairs. Only 2067 with nl-BE is measured with the region set before the language; every other pair in that order keeps the refusal or the answer it had. Under the pair Format and StrSubstNo write the region's separators (nl-BE `.` and `,`, fr-BE U+202F and `,`, fr-CH U+00A0 and `,`, de-CH U+2019 and `.`), its short date (05/03/24, in the two Swiss regions 05.03.24), DateTime and 24-hour Time, the language's Boolean, Option and Enum texts, and Format(Integer, 0, 9). Format(Date, 0, 4) and <Month Text> <Weekday Text> are measured for Tuesday 5 March 2024 only (maart dinsdag, mars mardi, März Dienstag). In 2067 the March and Tuesday names are written without a region too. CurrReport.FormatRegion := 'en-US' after nl-BE, fr-BE or fr-CH and the language 1033 reads back en-US and formats as no region. fr-FR as a region is not part of this entry, and neither is a SaveAs. Every other pair keeps the refusal or the answer it had.",
    tests: "No Microsoft test: a reporter's report prints per document in the customer's language and region. Corpus PR 3087 (aldevtools/BusinessCentral.AL.Language.Tests), codeunit \"LT RBR Tests\", its Run and RunModal cases.",
    probe: "Corpus PR 3087 (open): codeunit \"LT RBR Tests\".",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr3087:"LT RBR Tests""#],
        since: "2026-12-30",
    },
}
