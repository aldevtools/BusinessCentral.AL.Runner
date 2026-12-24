ReportExtSaveValues => {
    id: "report-ext-save-values",
    assumed: "A report with SaveValues = true on its request page has one or more reportextensions that change the run. Those of them with request page fields on their own variables belong to one app, the report's own or an app that depends on it. The variables have type Boolean, Text, Code, Integer, Decimal, Date, DateTime, Option, Enum or Guid. A page closed by OK stores what the fields show. A page closed by an error of the handler, or left open by it, stores nothing; for a Boolean only where the value is the stored one, or the first value with nothing stored. The next run starts from the stored values, and a variable that code wrote before the page opened keeps the written value, a default value too. A RunModal whose handler raises leaves the report variable fresh: the next RunModal of it shows the stored values, and what the caller writes between the two stays. SaveAs in Xml on a report variable, with an empty parameter string and no RecordRef, starts from a stored Boolean or Text of the report and of its extensions, and a value that code wrote stays. A stored data item record that holds no filter but those of the report's own DataItemTableView leaves the variable's record as it is. A var argument whose callee does not write its parameter is no write. Refused: a changed Boolean closed by a handler error or left open, fields of extensions of two apps, any other type, another second run after an error in the run, a SaveAs on a report variable where another stored value is of another type or a stored data item record holds another filter, any other run without the request page and without parameters where an unwritten variable of an extension holds another value than the stored one, and a variable that a var argument or a builtin may have written with the value it held, where another value is stored.",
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
            r#"corpus-pr2736:"RPT SVX Close Tests"/Caller_SaveAs_AfterSaveAsXml"#,
            r#"corpus-pr2736:"RPT SVX Close Tests"/Caller_SaveAs_BranchNotTaken"#,
        ],
        since: "2026-12-24",
    },
}
