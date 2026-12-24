ReportExtSaveValues => {
    id: "report-ext-save-values",
    assumed: "A report with SaveValues = true on its request page, run through a request page handler, has one reportextension that changes the run, of the report's own app, with request page fields on its own variables. OK stores a variable of type Boolean, Integer, Decimal, Date, DateTime, Option, Enum, Code, Guid or Text, and the next run shows it. After a handler error or a handler that ends without an action, the next run shows the old value of such a variable. A Text or Boolean variable that a procedure of the extension, run on the report variable before the run, writes keeps the caller's value over the stored one.",
    tests: "No Microsoft test. al-runner issue 10582.",
    probe: "Corpus pull request 2736, codeunits \"RPT SVX Types Tests\" and \"RPT SVX Close Tests\": extension fields after OK, SaveAsXml, Cancel, no action and a handler error, and the value of a procedure run before the run.",
    awaiting: Awaiting {
        issues: &[10582],
        cases: &[
            r#"corpus-pr2736:"RPT SVX Types Tests"/SaveValues_ExtensionTypes_SecondRun"#,
            r#"corpus-pr2736:"RPT SVX Close Tests"/Close_HandlerError_AssertError"#,
            r#"corpus-pr2736:"RPT SVX Close Tests"/Close_HandlerError_TryFunction"#,
            r#"corpus-pr2736:"RPT SVX Close Tests"/Close_NoAction"#,
            r#"corpus-pr2736:"RPT SVX Close Tests"/Caller_RunModal_AfterOk"#,
            r#"corpus-pr2736:"RPT SVX Close Tests"/Caller_RunModal_AfterOk_FlagTrueOverFalse"#,
            r#"corpus-pr2736:"RPT SVX Close Tests"/Caller_RunModal_AfterSaveAsXml"#,
            r#"corpus-pr2736:"RPT SVX Close Tests"/Caller_RunModal_AfterSaveAsXml_FlagTrueOverFalse"#,
        ],
        since: "2026-12-24",
    },
}
