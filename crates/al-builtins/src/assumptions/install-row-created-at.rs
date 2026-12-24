InstallRowCreatedAt => {
    id: "install-row-created-at",
    assumed: "SystemCreatedAt of a row that install code added is earlier than the Login Datetime of a test session that reads it. The stamps of such rows keep the order of the calls that added them, in every insert form (buffered plain Insert, checked Insert, Insert with arguments, RecordRef.Insert, DataTransfer.CopyRows, an insert of an event subscriber). Answered only for a record's own field read of a stored row in a test session, in a table no NavApp.LoadPackageData of install code added rows to and whose order of install rows is known. Install code, its clock, the stored rows and every other value are those of the run clock. The distance to the login is the runner's, at least 5 minutes after the last install stamp; on BC it is the time from publish to login. Not served: every other reader of the stamp (a filter, a sort, FieldRef, a query, a FlowField, a TestPage, an XmlPort, DataTransfer, TestField), a temporary copy, and the row after the test's own Modify answer the stored stamp. So two reads of one stamp can differ, only in a test that already carries this assumption (al-runner issue 11454). Refused in a table of an app with two or more install routines in one part (per company, or per database): SystemModifiedAt and SystemRowVersion (ADR-046 amendment 3), and SystemCreatedAt where two routines of one codeunit write the table or where the table has loaded rows.",
    tests: "No Microsoft test: the install tests of the corpus read it.",
    probe: "Corpus PR 2614: tests/al-language-install-session/IsInstallClockTests.al (cells IsInstallClock*), green on a local BC of the 28 series, minor 5; its CI has not run yet. The rows of a dependency app's install code are measured on a local BC only (series 27 minor 5, 28 minor 5, 29 minor 0), not by a corpus case. Run order: corpus PR 2395 (merged on corpus master, not yet in the pin), LTBWSubscriberOrderTests.Codeunit.al:74 and :116, IcInstallCanCreateTaskTests.al:105. Still to measure: the SystemCreatedAt of a row NavApp.LoadPackageData adds against the login and against the insert of another install routine (al-runner issue 11395), and each other reader of the stamp (al-runner issue 11454).",
    awaiting: Awaiting {
        issues: &[11009, 11395, 11454],
        cases: &[
            r#"corpus-pr2395:"LT BW Subscriber Order Tests""#,
            r#"corpus-pr2395:"LT IC Install CCT Tests""#,
        ],
        since: "2026-12-20",
    },
}
