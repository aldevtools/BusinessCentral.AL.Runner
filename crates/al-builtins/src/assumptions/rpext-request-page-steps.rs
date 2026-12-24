RpextRequestPageSteps => {
    id: "rpext-request-page-steps",
    assumed: "Steps of the request page of a report whose reportextensions change the run and declare triggers on it, which the pinned corpus does not hold yet (al-sema lower/ext_request_page.rs `request_trigger_assumes`, al-vm pages/request_ext_triggers.rs). (1) The report is in another app than an extension: the triggers run as in one app, the report's before the extensions'. (2) The report's page and an extension's both declare OnQueryClosePage: the report's runs first, then the extensions', all in the same pass. (3) Run or RunRequestPage on a report variable: what a procedure of the extension set on the variable before reaches the triggers and the run. (4) An error raised in a trigger or by the handler while the page is open leaves the run as it does for a report without extension. (5) A handler that leaves the page open, or raises, closes it with Cancel: OnQueryClosePage and OnClosePage of the report, then of the extensions.",
    tests: "No Microsoft test reaches this shape here. The reporter of al-runner issue 6924 describes the shape (an extension of a Base Application report in another app).",
    probe: "Corpus PR 2391 (aldevtools/BusinessCentral.AL.Language.Tests, merged, not pinned yet), tests/al-language/reports/extensions/ErqRequestPageMatrix.al (codeunits 88220 to 88230) and ErqRequestPageXApp.al (88242, 88243), and corpus PR 1960 (merged, not pinned yet), W3RpExtRequestPage.al cells 17 to 19. Measured with the same result on each supported major.",
    awaiting: Awaiting {
        issues: &[6924, 10580],
        cases: &[
            r#"corpus-pr1960:"LT OR RpExt Own Record"/RunModal_CrossAppBase_ExtProcedureBeforeRun_ReachesTriggers"#,
        ],
        since: "2026-12-24",
    },
}
