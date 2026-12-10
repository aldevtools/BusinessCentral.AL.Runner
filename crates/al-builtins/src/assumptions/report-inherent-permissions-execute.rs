ReportInherentPermissionsExecute => {
    id: "report-inherent-permissions-execute",
    assumed: "In a session whose permissions a test lowered with one assigned set (SetExactPermissionSet), a report that declares InherentPermissions = X (alone or with InherentEntitlements = X), has an RDLC layout, a dataset, no reportextension and UseRequestPage = false, is run by Report.Run(Id) and Report.RunModal(Id) and written by Report.SaveAs(Id, '', Xml, OutStream) with the result used, where the set grants no Execute on it: the run goes on and its OnPreReport runs (ReportInherentExecute.al:54-78, 81-105, 108-140 at aacd9ef4, the reports ap_ and ab_ of group A). Measured and unchanged, so not marked: a report without the property, or with InherentEntitlements alone, raises the Execute denial in Run and RunModal (an_ and ae_; pinned for Run of a plain report by corpus \"LT Y24 Perm Execute\", tdonly_report_run), and its SaveAs with the result used answers false and runs nothing. Not measured, so refused: a report that declares InherentPermissions with any other value (x, RX, R, RIMD) refuses wherever the Execute check would deny it; a report with the property that is started any other way (a report variable, a RequestWindow argument, Execute, Print, a processing-only report, a request page, an empty dataset, a reportextension, two assigned sets) refuses at the Execute check, and so does every Report.SaveAs start of such a report outside the served form (a dropped result, a report variable, a RecordRef, another format, parameters, two sets), also where the report has no trigger.",
    tests: "No Microsoft test. The probe measured every supported version (on the newest the SaveAs result is the Company Information read of corpus \"LT Y24 Perm Object Reads\"/Y24_P17_ReportNoRequestPage, not this entry).",
    probe: "Corpus PR 2075, permissions/report-inherent/ReportInherentExecute.al and ReportInherentObjects.al (codeunit \"LT RI Report Execute\"): SetExactPermissionSet of a set without Execute (group A) and of one with it (group C), four reports each (no property, InherentPermissions = X, InherentEntitlements = X, both) through Report.Run, Report.RunModal and Report.SaveAs; measured on every supported version by the corpus writer.",
    awaiting: Awaiting {
        issues: &[8080],
        cases: &[
            r#"corpus-pr2075:"LT RI Report Execute""#,
        ],
        since: "2026-12-09",
    },
}
