InstallRowCreatedAt => {
    id: "install-row-created-at",
    assumed: "The clock of install code, of the login and company-open subscribers of an install session included, lies before the Login Datetime of the test session, and SystemCreatedAt of a row is that clock at the call that adds the row, in every insert form (buffered plain Insert, checked Insert, Insert with arguments, RecordRef.Insert, DataTransfer.CopyRows, an insert of an event subscriber). Install code runs 5 minutes before the run clock, but not before midnight (ADR-045 amendment 2026-12-23); BC's own gap is the time between publish and login. Flagged: every read of SystemCreatedAt of a row install code wrote, in the table of any app: from a Record or FieldRef, by a record find, count, sum, DeleteAll or ModifyAll filtered or sorted on it, by a query column or a FlowField. Not flagged: a row NavApp.LoadPackageData added to a table that fewer than two install routines in one part (per company, or per database) write, whose stamp is answered as before without being measured (al-runner issue 11395). Refused in a table that two or more such routines write: SystemModifiedAt and SystemRowVersion (ADR-046 amendment 3).",
    tests: "No Microsoft test: the install tests of the corpus read it.",
    probe: "Corpus PR 2614: tests/al-language-install-session/IsInstallClockTests.al (cells IsInstallClock*), green on a local BC of the 28 series, minor 5; its CI has not run yet. The rows of a dependency app's install code are measured on a local BC only (series 27 minor 5, 28 minor 5, 29 minor 0), not by a corpus case. Run order: corpus PR 2395 (merged on corpus master, not yet in the pin), LTBWSubscriberOrderTests.Codeunit.al:74 and :116, IcInstallCanCreateTaskTests.al:105. Still to measure: the order of the SystemCreatedAt of a row NavApp.LoadPackageData adds against the login and against the insert of another install routine (al-runner issue 11395).",
    awaiting: Awaiting {
        issues: &[11009, 11395],
        cases: &[
            r#"corpus-pr2395:"LT BW Subscriber Order Tests""#,
            r#"corpus-pr2395:"LT IC Install CCT Tests""#,
        ],
        since: "2026-12-20",
    },
}
