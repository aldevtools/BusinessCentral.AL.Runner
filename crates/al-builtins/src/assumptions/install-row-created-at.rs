InstallRowCreatedAt => {
    id: "install-row-created-at",
    assumed: "SystemCreatedAt of a row that install code wrote is the time the runtime inserted the row, and the rows follow the order the runtime runs the install routines in. Covered: the test session logs in after every row the install code wrote, in any table, once, whether or not a row was read first (IsInstallSessionTests.al:71-74 of corpus b9d177abd); the Session and Active Session rows show that login time; a read of SystemCreatedAt of an install row is flagged, in a table of one routine and of two or more alike (a row that the test modified is no install row after the write, and is not flagged). The latest SystemCreatedAt of the rows of one table is earlier than the Login Datetime of the test session, and the latest SystemCreatedAt of the rows of the app installed first is earlier than the first row of the app installed after it. Not covered: the order of two rows of one app by SystemCreatedAt (two rows of one routine, two routines of one app, plain Insert and `if Insert() then`; cells with the probe writer, issue 11009). A read cannot tell a comparison of two rows of one app from the pinned read of the latest time (IsInstallSessionTests.al:66-67 compares rows of one app pairwise), so it is answered the same way (the insert time of the runtime, which follows the run order) and the pass is flagged. SystemModifiedAt and SystemRowVersion of those rows stay refused (ADR-046 amendment 3).",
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
