NoCompanyReadErrorCode => {
    id: "no-company-read-error-code",
    assumed: "In a session with no company chosen (per-database install code), GetLastErrorCode after a read of a per-company table by a record that names no company (`You must choose a company before you can access the \"<table caption>\" table.`) answers DB:Ok, for IsEmpty, Count, FindFirst, FindLast, Find('-'), Find('='), Get and FindSet of a Record and a RecordRef. Measured on BC on Linux (the 28 series, minor 5) and not confirmed on Windows: DB:Ok is a suspect value there. The 27 series, minor 5, and the 29 series, minor 0, are taken to answer the same. The error of CalcFields, CalcSums and writes, and every other reader of the code (GetLastErrorObject), keep refusing.",
    tests: "No Microsoft test. The probe logs the code and no test asserts it.",
    probe: "Corpus PR 2729, tests/al-language-install-session/NciNamedCompany.al:282-283 (logs GetLastErrorText and GetLastErrorCode of each read) and NciNamedCompanyTests.al:8-10 (header: the code was DB:Ok, logged and not asserted)",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2729:"LT NCI Named Company Tests""#],
        since: "2026-12-26",
    },
}
