ReportRequestPageOwnVariableControls => {
    id: "report-request-page-own-variable-controls",
    assumed: "A control of a report's request page names, in this order: a field of the request page's source table, a variable of the request page's own var section, a global of the report. A control of a report extension sees, of the request page's variables, only the protected ones, before the report's global of that name; its write reaches the variable also when the extension changes the run. On a request page whose source table is temporary and holds no row, a variable control reads blank until the test writes it, and the variable keeps its value.",
    tests: "No Microsoft test. Corpus PR 2680, codeunit \"LT RQ ReqPage Tests\"; standalone probes on a BC 28.5 container (scratch apps of al-runner issue 11500).",
    probe: "Corpus PR 2680: own control with a report variable of the same name, extension control with a private and a protected request page variable, a field beside a variable of the same name, an empty and a filled temporary source table.",
    awaiting: Awaiting {
        issues: &[11500],
        cases: &[r#"corpus-pr2680:"LT RQ ReqPage Tests""#],
        since: "2026-12-24",
    },
}
