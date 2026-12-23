ReportInherentPermissionsExecute => {
    id: "report-inherent-permissions-execute",
    assumed: "A report that declares InherentPermissions, InherentEntitlements or both with the text `X`. (1) Where no permission is lowered (no test lowered it, outside a test method or in a test method whose own [TestPermissions] is absent, InheritFromTestCodeunit, Disabled or the value of its codeunit) the two properties decide nothing: the session checks no permission, so the report runs as one without them, whatever starts it (Run, RunModal, SaveAs, Execute, a variable or the object number, a request page, a substituted report, an event subscriber, install code) and in every trigger. Kept refused there: a test method that says Restrictive or NonRestrictive in a codeunit of another value (corpus PR 2136, cell 28 G5_28: BC's answer differs by host), and a permission set assigned or cleared while such a report is on the stack. (2) A lowered session: served only from test code with no event subscriber on the call stack and no bound SubstituteReport subscriber that changes the report id, with one assigned set (SetExactPermissionSet): a report of the probe's shape (RDLC layout, UseRequestPage = false, no request page, no reportextension, one data item over the probe's table with raw field columns, OnPreReport its only trigger, which inserts one log row with a text that fits the field and does nothing else (no `with` either, no subscriber to an event of the log table and no global insert trigger on it), and no procedure, report properties only UsageCategory, ApplicationArea, DefaultRenderingLayout, UseRequestPage and the two Inherent ones, no property on a data item or column): Report.Run(Id), Report.RunModal(Id) and Report.SaveAs(Id, '', Xml, OutStream) with the result used go on and OnPreReport runs under a set without Execute (ReportInherentExecute.al:54-140, ap_ and ab_ at aacd9ef4; the test codeunit has TestPermissions = Disabled, :26); InherentEntitlements = X alone raises the denial in Run and RunModal and the SaveAs answers false (ae_); a set that grants Execute runs the same three starts (:143-197, group C). Every other form in a lowered session refuses as on main, and so does any other text of either property everywhere.",
    tests: "No Microsoft test. The probes of corpus PRs 2075 and 2136 measured every supported version; the start forms of corpus PR 2582 were measured in a standalone app on the 28 series, minor 5.",
    probe: "Clause 1: corpus PR 2582 (codeunits \"LT RIF Tests\" and \"LT RIB Tests\") and corpus PR 2136 (codeunits \"LT RIT Twin Tests\" and \"LT RIT Twin10 Tests\"): a report with X, E and both against its twin without the property. Clause 2: corpus PR 2075, permissions/report-inherent/ReportInherentExecute.al and ReportInherentObjects.al (codeunit \"LT RI Report Execute\"): SetExactPermissionSet of a set without Execute (group A) and of one with it (group C).",
    awaiting: Awaiting {
        issues: &[8080, 10589],
        cases: &[
            r#"corpus-pr2075:"LT RI Report Execute""#,
            r#"corpus-pr2136:"LT RIT Twin Tests""#,
            r#"corpus-pr2136:"LT RIT Twin10 Tests""#,
            r#"corpus-pr2582:"LT RIF Tests""#,
            r#"corpus-pr2582:"LT RIB Tests""#,
        ],
        since: "2026-12-09",
    },
}
