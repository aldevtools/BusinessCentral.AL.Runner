DotnetTimeTextOutsideReportRun => {
    id: "dotnet-time-text-outside-report-run",
    assumed: "A .NET text of a time in report code outside a started run has the session's culture, so a plain space before AM or PM: in a [ReportHandler] that answers Report.RunRequestPage and in the request page's OnInit before it, in the request page's OnInit before the error of a SaveAs of a processing-only report, and in a procedure of a report variable, with and without the property FormatRegion = 'de-DE'. The probe reads DateTime.ToString() and ToString('t'); the other forms and the patterns of the same culture follow from corpus codeunit 99043. Not covered: after FormatRegion := 'de-DE' on a report variable, a procedure of it has the German culture on BC; the runner keeps en-US there, as before. A subscriber to an event that the call raises and a property other than de-DE are not measured.",
    tests: "No Microsoft test: the probe's run on a local BC on Linux of the 28 series (minor 5), and the same places in the neighbor app dotnet-ampm-plain-space on a local BC on Linux of the 29 series (minor 0).",
    probe: "tests/al-language-onprem-dotnet/dotnet/datetime-ampm-places/LTDtPlacesTests.Codeunit.al (corpus pull request 3143, codeunit 99429).",
    awaiting: Awaiting {
        issues: &[10613],
        cases: &[
            r#"corpus-pr3143:"LT DtPl Tests"/ReportHandlerReqPage_OnInit"#,
            r#"corpus-pr3143:"LT DtPl Tests"/ReportHandlerReqPage_Handler"#,
            r#"corpus-pr3143:"LT DtPl Tests"/ReportHandlerReqPageDe_OnInit"#,
            r#"corpus-pr3143:"LT DtPl Tests"/ReportHandlerReqPageDe_Handler"#,
            r#"corpus-pr3143:"LT DtPl Tests"/SaveProcOnly_RequestPageOnInit"#,
            r#"corpus-pr3143:"LT DtPl Tests"/SaveProcOnlyDe_RequestPageOnInit"#,
            r#"corpus-pr3143:"LT DtPl Tests"/VariableProcedure_NoRegion"#,
            r#"corpus-pr3143:"LT DtPl Tests"/VariableProcedure_PropertyDe"#,
        ],
        since: "2027-01-01",
    },
}
