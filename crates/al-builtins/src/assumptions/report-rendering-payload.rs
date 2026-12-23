ReportRenderingPayload => {
    id: "report-rendering-payload",
    assumed: "The RenderingPayload that OnPreRendering of a report and its reportextensions leave: (1) with two or more extensions' triggers, they run after the report's own trigger in object id order and share one payload; (2) the payload is read once, after the last trigger; a member name other than version, saveformat, primaryDocument, attachments, additionalDocuments and protection, or a measured value of the wrong type, raises 'Unable to deserialize report rendering payload.' (ReportRendering:Json); (3) in a run that writes the dataset with an extension trigger, a payload of measured accepted values changes nothing; (4) Report.SaveAs of a report without a layout with its answer used answers false on such a payload and holds the error. Not assumed, and kept as before: a run of the report's own trigger alone with an accepted payload, or with a value no cell measured. Refused when an extension declares the trigger: a rendering run with an accepted payload, and a value no cell measured.",
    tests: "al-runner issue 10640: the reporter's tests run a reportextension whose OnPreRendering adds to the payload. Measured on a local BC with Report.SaveAs as Xml, one report and two reportextensions of one app, and a ProcessingOnly report with Report.Run.",
    probe: "Corpus pull request 2623, reports/layouts-saveas. Not measured, each needs a probe: a rendering run with a non-empty valid payload, CurrReport.Quit/Break/Skip in the trigger, extensions of different apps, Print.",
    awaiting: Awaiting {
        issues: &[10640],
        cases: &[r#"corpus-pr2623:"PR Payload Tests""#],
        since: "2026-12-23",
    },
}
