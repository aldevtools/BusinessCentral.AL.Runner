InstallRowCreatedAt => {
    id: "install-row-created-at",
    assumed: "The test session of an app whose install code wrote rows logs in after the last of those rows, and its clock starts no earlier than that login. Covered: Login Datetime of the Session and Active Session rows is later than SystemCreatedAt of every install row, in any table, and is not later than CurrentDateTime() or than SystemCreatedAt of a row the test inserts, whether the install code called Sleep or not; the login is set once, whether or not a row was read first, and a baseline that a test codeunit left (Disabled isolation) keeps the login its install gave (IsInstallSessionTests.al:71-74 of corpus b9d177abd). A baseline without install rows keeps the login and the clock it had. The pass is flagged from the moment the session has read both that login and SystemCreatedAt of an install row of a table that one install routine writes (a row that the test modified is no install row after the write, and is not flagged); the read of that time alone, or of the login alone, is not flagged. Not covered, so refused as before: SystemCreatedAt of an install row of a table that two or more install routines of one app write, which is the order of two rows of one app by SystemCreatedAt (two rows of one routine, two routines of one app, plain Insert and `if Insert() then`: cells with the probe writer, issue 11009). SystemModifiedAt and SystemRowVersion of those rows stay refused (ADR-046 amendment 3).",
    tests: "No Microsoft test: the install-session tests of the corpus read it.",
    probe: "Corpus PR 2395 (merged on corpus master, not yet in the pin): tests/al-language/events/general/LTBWSubscriberOrderTests.Codeunit.al InstallOrder_ThisApp_FiveSubscribersPerCompanyAndPerDatabase :74 and InstallOrder_DependencyAppA_TwoSubscribersAndCompanyOpenCalls :116, tests/al-language/install-upgrade/IcInstallCanCreateTaskTests.al XAppAInstall_CanCreateTask_InInstallTriggers :105, tests/al-language/record/BfInstallTests.al InstallLog_RowsOfThisApp_InIdOrder, tests/al-language/install-upgrade/WlInstallWindowsLanguageTests.al, tests/al-language-install-session/IsInstallSessionTests.al.",
    awaiting: Awaiting {
        issues: &[11009],
        cases: &[
            r#"corpus-pr2395:"LT BW Subscriber Order Tests""#,
            r#"corpus-pr2395:"LT IC Install CCT Tests""#,
        ],
        since: "2026-12-20",
    },
}
