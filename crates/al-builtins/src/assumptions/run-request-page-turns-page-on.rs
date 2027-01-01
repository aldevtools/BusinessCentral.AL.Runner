RunRequestPageTurnsPageOn => {
    id: "run-request-page-turns-page-on",
    assumed: "RunRequestPage turns the UseRequestPage setting of the report on before its request page opens, also after UseRequestPage(false) on the variable and for a report that declares UseRequestPage = false: UseRequestPage() answers true in the request page's OnOpenPage and OnQueryClosePage, in the report's triggers when the page refused to close and the report runs, and on the variable after the call, whether the page closed with OK, with Cancel or refused to close. Only an answer that would be false without the call passes through this entry. A call that ends in an error leaves the setting as it was (not measured, as before).",
    tests: "No Microsoft test is known to need it. Before it, the runner answered false.",
    probe: "Corpus PR 3257 (open), codeunit \"QCL View Tests\". Measured with standalone probe apps on a local BC of the 28 series.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr3257:"QCL View Tests"/Window_VarParams_SetFalse"#,
            r#"corpus-pr3257:"QCL View Tests"/WindowProperty_Params"#,
            r#"corpus-pr3257:"QCL View Tests"/WindowProperty_VarParams"#,
            r#"corpus-pr3257:"QCL View Tests"/Closed_Ok_SetFalse"#,
            r#"corpus-pr3257:"QCL View Tests"/Closed_Cancel_SetFalse"#,
        ],
        since: "2027-01-01",
    },
}
