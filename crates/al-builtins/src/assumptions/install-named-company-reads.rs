InstallNamedCompanyReads => {
    id: "install-named-company-reads",
    assumed: "In a session with no company chosen (per-database install code), a stored record of a per-company table that names a company (Record.ChangeCompany, RecordRef.Open with a company, RecordRef.ChangeCompany) reads exactly that company's rows, as a test session reads them: IsEmpty, Count, FindFirst, FindLast, Find('-'), Find('='), Get, FindSet and Next, also with a filter. A record that names no company fails on each of these reads (FindSet, not Next) with `You must choose a company before you can access the \"<table caption>\" table.`, the table name where the table has no Caption. Measured on the 28 series, minor 5; the 27 series, minor 5, and the 29 series, minor 0, are not measured yet and are taken to do the same. Not covered, and refused: writes, CalcFields, CalcSums, Find with another search text, FindSet and Next with an argument, and a named company's rows of a Microsoft table other than User Login (its rows from before the install are not in the runtime).",
    tests: "No Microsoft test. Needed for the reads of a named company beyond the pinned ones of User Login (review of the change that serves corpus:\"LT UL9 Install Read Tests\").",
    probe: "Corpus PR 2729 (draft), tests/al-language-install-session/NciNamedCompanyTests.al: per-company install code writes two rows into the session company and one into My Company, per-database install code reads both and the record without a company, on a table without and with a Caption and on a table of a dependency app. A local run gave the expected values.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2729:"LT NCI Named Company Tests""#],
        since: "2026-12-24",
    },
}
