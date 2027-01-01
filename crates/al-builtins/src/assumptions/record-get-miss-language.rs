RecordGetMissLanguage => {
    id: "record-get-miss-language",
    assumed: "The text of the error that Get of a record variable raises for a row that does not exist is German under GlobalLanguage 1031 and Danish under 1030, with the table and field name and the key value as in English. Served for a stored table, read in the session's company, whose key is one Code field, neither table nor field with a caption of its own, by one Text or Code value, outside a report and a page background task. The language is what GlobalLanguage(n) set in a call that still runs, else what the session started with. This is served in a test codeunit with RequiredTestIsolation = Disabled on BC's TestRunnerHub and in a session that StartSession starts from a session with a client: its company-open subscribers use the language of the starting session, its codeunit the language that those subscribers left. Every other language, table, key, error text and session keeps the English text.",
    tests: "None known: no Microsoft test reads this text in another language.",
    probe: "Open corpus PR 2924, tests/al-language/session/started-session-host-values/StartedSessionHostValuesTests.al, codeunit \"LT SHV Tests\", measured on the 28 series, minor 5. Still to measure: a test codeunit under another isolation, a record of another company, a temporary record, a table or field with a caption, a key of two fields or of another type, Get by a RecordId, GetLastErrorText with the customer data left out, other languages, and other error texts.",
    awaiting: Awaiting {
        issues: &[11772],
        cases: &[
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_VAR_TEST"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_VAR_OPEN"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_VAR_LOGIN"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_VAR_COMPL"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_VAR_RUN"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_VAR_AFTER"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_VARCOMP_TEST"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_VARCOMP_OPEN"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_VARCOMP_RUN"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_SETOPEN_RUN"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_NESTVAR_OPEN2"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_NESTVAR_RUN2"#,
        ],
        since: "2027-01-01",
    },
}
