ReportInherentPermissionsExecute => {
    id: "report-inherent-permissions-execute",
    assumed: "In a session whose permissions a test lowered with one assigned set (SetExactPermissionSet), a report that declares InherentPermissions = X (alone or with InherentEntitlements = X), has an RDLC layout, a dataset and UseRequestPage = false, is run by Report.Run(Id) and Report.RunModal(Id) and written by Report.SaveAs(Id, '', Xml, OutStream) with the result used, where the set grants no Execute on it: the run goes on and its OnPreReport runs (ReportInherentExecute.al:60-77, 87-104, 114-139, the reports ap_ and ab_ of group A). Measured and unchanged, so not marked: a report without the property, or with InherentEntitlements alone, raises the Execute denial in Run and RunModal (an_ and ae_; pinned for Run of a plain report by corpus \"LT Y24 Perm Execute\", tdonly_report_run), and its SaveAs with the result used answers false and runs nothing. A report with the property started any other way (a report variable, a RequestWindow argument, Execute, Print, a processing-only report, a request page, two assigned sets, a SaveAs with a dropped result, another format, parameters, a RecordRef or a report variable) is not measured: the Execute check that denies it refuses (a start that reaches no Execute check keeps the answer it had).",
    tests: "No Microsoft test. The probe measured BC 27.5, 28.5 and 29.0 (the SaveAs result on 29.0 is the Company Information read of corpus \"LT Y24 Perm Object Reads\"/Y24_P17_ReportNoRequestPage, not this entry).",
    probe: "Corpus PR 2075, permissions/report-inherent/ReportInherentExecute.al and ReportInherentObjects.al (codeunit \"LT RI Report Execute\"): SetExactPermissionSet of a set without Execute (group A) and of one with it (group C), four reports each (no property, InherentPermissions = X, InherentEntitlements = X, both) through Report.Run, Report.RunModal and Report.SaveAs; local BC 27.5, 28.5 and 29.0 by the corpus writer.",
    awaiting: Awaiting {
        issues: &[8080],
        cases: &[
            r#"corpus-pr2075:"LT RI Report Execute""#,
        ],
        since: "2026-12-09",
    },
}
