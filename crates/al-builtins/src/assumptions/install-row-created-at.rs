InstallRowCreatedAt => {
    id: "install-row-created-at",
    assumed: "SystemCreatedAt of a row that install code wrote is the time the runtime inserted the row, and the rows follow the order the runtime runs the install routines in. Covered: the Active Session row of the test session logs in after the latest SystemCreatedAt of the install rows the session has read, in any table (IsInstallSessionTests.al:71-74 of corpus b9d177abd); in a table that an app with two or more install routines in one part writes, the read itself is flagged. The latest SystemCreatedAt of the rows of one table is earlier than the Login Datetime of the test session, and the latest SystemCreatedAt of the rows of the app installed first is earlier than the first row of the app installed after it. Not covered: the order of two rows of one app by SystemCreatedAt. A read cannot tell what a test compares, so it is answered the same way (the insert time of the runtime, which follows the run order) and the pass is flagged; no test pins it. SystemModifiedAt and SystemRowVersion of those rows stay refused (ADR-046 amendment 3).",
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
