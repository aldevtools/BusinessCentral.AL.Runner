InstallRowCreatedAt => {
    id: "install-row-created-at",
    assumed: "SystemCreatedAt of a row that install code wrote follows the run order of the install routines and is earlier than the Login Datetime of the test session. Covered: a table that an app with two or more install routines in one part (per company, or per database) writes, where every install routine that writes it, in both parts, adds its rows with `if Record.Insert() then` and is not in one codeunit with another install subscriber of the part. Install code runs 12 hours before the run clock (ADR-045 amendment 2026-12-23), so its rows are older than the login; BC's own gap is the time between publish and login. Every read of that SystemCreatedAt by a Record or FieldRef in a test is flagged, and so is a record find, count, sum, DeleteAll or ModifyAll filtered or sorted on it. A query and a FlowField over it are not flagged. Flagged as well, not told apart: a table that install code also fills through NavApp.LoadPackageData with a table id known only at run time, or through an event subscriber of an install write. Not covered, refused: a table a routine of the app adds rows to with a plain Insert(), an Insert with arguments, an Insert on a RecordRef, NavApp.LoadPackageData with a constant table id or DataTransfer.CopyRows; two install subscribers of one codeunit; a table a Company Triggers or login event subscriber of an app under test writes (the install session of every app installed later runs those subscribers too, issue 11009); SystemModifiedAt and SystemRowVersion of the same rows (ADR-046 amendment 3).",
    tests: "No Microsoft test: the install tests of the corpus read it.",
    probe: "Corpus PR 2395 (merged on corpus master, not yet in the pin): tests/al-language/events/general/LTBWSubscriberOrderTests.Codeunit.al:74 InstallOrder_ThisApp_FiveSubscribersPerCompanyAndPerDatabase and :116 InstallOrder_DependencyAppA_TwoSubscribersAndCompanyOpenCalls, tests/al-language/install-upgrade/IcInstallCanCreateTaskTests.al:105 XAppAInstall_CanCreateTask_InInstallTriggers. Still to measure: SystemCreatedAt of a plain Insert() of one install codeunit against an `if Insert() then` of a later one.",
    awaiting: Awaiting {
        issues: &[11009],
        cases: &[
            r#"corpus-pr2395:"LT BW Subscriber Order Tests""#,
            r#"corpus-pr2395:"LT IC Install CCT Tests""#,
        ],
        since: "2026-12-20",
    },
}
