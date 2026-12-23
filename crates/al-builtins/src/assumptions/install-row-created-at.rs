InstallRowCreatedAt => {
    id: "install-row-created-at",
    assumed: "The clock of install code, of the login and company-open subscribers of an install session included, lies before the Login Datetime of the test session, and SystemCreatedAt of a row is that clock at the call that adds the row, in every insert form (buffered plain Insert, checked Insert, Insert with arguments, RecordRef.Insert, DataTransfer.CopyRows, an insert of an event subscriber). Install code runs 5 minutes before the run clock, but not before midnight (ADR-045 amendment 2026-12-23); BC's own gap is the time between publish and login. Flagged: every DateTime that lies in the time install code ran and is read from a field, of any table: SystemCreatedAt, SystemModifiedAt, and a field install code filled with CurrentDateTime; read from a Record or FieldRef, by a record find, count, sum, DeleteAll or ModifyAll filtered or sorted on a DateTime field, by a query column or a FlowField. Known limit, not flagged: a Date, a Time, a Text or a number made from the install clock, and a DateTime computed from it that lies outside that time (al-runner issue 11416). A row NavApp.LoadPackageData adds is not stamped by the install clock: it keeps the run clock and carries no flag (al-runner issue 11395). Refused in a table of an app with two or more install routines in one part (per company, or per database): SystemModifiedAt and SystemRowVersion (ADR-046 amendment 3), and SystemCreatedAt of a loaded row, or where two routines of one codeunit write the table.",
    tests: "No Microsoft test: the install tests of the corpus read it.",
    probe: "Corpus PR 2614: tests/al-language-install-session/IsInstallClockTests.al (cells IsInstallClock*), green on a local BC of the 28 series, minor 5; its CI has not run yet. The rows of a dependency app's install code are measured on a local BC only (series 27 minor 5, 28 minor 5, 29 minor 0), not by a corpus case. Run order: corpus PR 2395 (merged on corpus master, not yet in the pin), LTBWSubscriberOrderTests.Codeunit.al:74 and :116, IcInstallCanCreateTaskTests.al:105. Still to measure: the SystemCreatedAt of a row NavApp.LoadPackageData adds against the login and against the insert of another install routine (al-runner issue 11395).",
    awaiting: Awaiting {
        issues: &[11009, 11395],
        cases: &[
            r#"corpus-pr2395:"LT BW Subscriber Order Tests""#,
            r#"corpus-pr2395:"LT IC Install CCT Tests""#,
        ],
        since: "2026-12-20",
    },
}
