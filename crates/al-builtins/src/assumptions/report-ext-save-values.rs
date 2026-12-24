ReportExtSaveValues => {
    id: "report-ext-save-values",
    assumed: "A report with SaveValues = true on its request page has one or more reportextensions of one app that change the run, the report's own app or an app that depends on it, with request page fields on their own variables of type Boolean, Text, Code, Integer, Decimal, Date, DateTime, Option, Enum or Guid. A page closed by OK stores what the fields show. A page closed by an error of the handler, or left open by it, stores nothing; for a Boolean only where the value is the stored one, or the first value with nothing stored. The next run starts from the stored values, and a variable that code wrote before the page opened keeps the written value, a default value too. Refused: a changed Boolean closed by a handler error or left open, extensions of two apps, any other type.",
    tests: "No Microsoft test. al-runner issue 10582.",
    probe: "Corpus pull request 2736, codeunits \"RPT SVX Types Tests\", \"RPT SVX Close Tests\" and \"RPT SVX Matrix Tests\"; corpus pull request 2717, codeunit \"RMI Modify Added DataItems\", for report 302 with two extensions of a dependent app.",
    awaiting: Awaiting {
        issues: &[10582],
        cases: &[
            r#"corpus-pr2736:"RPT SVX Types Tests"/SaveValues_ExtensionTypes_SecondRun"#,
            r#"corpus-pr2736:"RPT SVX Types Tests"/Caller_RunModal_AfterOk_AllTypes"#,
            r#"corpus-pr2736:"RPT SVX Types Tests"/Caller_RunModal_AfterOk_TypeDefaults"#,
            r#"corpus-pr2736:"RPT SVX Types Tests"/Close_HandlerError_AllTypes"#,
            r#"corpus-pr2736:"RPT SVX Types Tests"/Close_NoAction_AllTypes"#,
            r#"corpus-pr2736:"RPT SVX Close Tests"/Caller_BranchNotTaken_Nothing"#,
            r#"corpus-pr2736:"RPT SVX Matrix Tests"/Matrix_Three_OK"#,
            r#"corpus-pr2736:"RPT SVX Matrix Tests"/Matrix_Dependency_OK"#,
            r#"corpus-pr2736:"RPT SVX Matrix Tests"/NothingStored_HandlerError_ThenCaller"#,
        ],
        since: "2026-12-24",
    },
}
