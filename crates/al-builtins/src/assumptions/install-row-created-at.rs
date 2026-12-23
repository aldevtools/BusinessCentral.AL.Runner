InstallRowCreatedAt => {
    id: "install-row-created-at",
    assumed: "The clock of install code, of the login and company-open subscribers of an install session included, lies before the Login Datetime of the test session, and SystemCreatedAt of a row is that clock at the call that adds the row, in every insert form (buffered plain Insert, checked Insert, Insert with arguments, RecordRef.Insert, DataTransfer.CopyRows, an insert of an event subscriber). Install code runs 12 hours before the run clock, but not before midnight (ADR-045 amendment 2026-12-23); BC's own gap is the time between publish and login. Flagged: (1) every read of SystemCreatedAt of a row install code wrote in a table that an app with two or more install routines in one part (per company, or per database) writes: from a Record or FieldRef, by a record find, count, sum, DeleteAll or ModifyAll filtered or sorted on it, by a query column or a FlowField; (2) in every app, an order or a difference of two DateTimes or Times that is another one without the 12 hours. Not flagged: an order or a difference that is the same either way, a DateTime of install code shown as text, and a sort on SystemCreatedAt of another table. Not covered, refused in the tables of (1): a row NavApp.LoadPackageData added; the tables of two install subscribers of one codeunit, whose run order is not known; SystemModifiedAt and SystemRowVersion (ADR-046 amendment 3).",
    tests: "No Microsoft test: the install tests of the corpus read it.",
    probe: "Corpus PR 2614: tests/al-language-install-session/IsInstallClockTests.al (cells IsInstallClock*), green on a local BC of the 28 series, minor 5; its CI has not run yet. The rows of a dependency app's install code are measured on a local BC only (series 27 minor 5, 28 minor 5, 29 minor 0), not by a corpus case. Run order: corpus PR 2395 (merged on corpus master, not yet in the pin), LTBWSubscriberOrderTests.Codeunit.al:74 and :116, IcInstallCanCreateTaskTests.al:105. Still to measure: SystemCreatedAt of a row NavApp.LoadPackageData adds.",
    awaiting: Awaiting {
        issues: &[11009],
        cases: &[
            r#"corpus-pr2395:"LT BW Subscriber Order Tests""#,
            r#"corpus-pr2395:"LT IC Install CCT Tests""#,
        ],
        since: "2026-12-20",
    },
}
