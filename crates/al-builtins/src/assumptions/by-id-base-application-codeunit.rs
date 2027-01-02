ByIdBaseApplicationCodeunit => {
    id: "by-id-base-application-codeunit",
    assumed: r#"A subscriber written with a bare object id to an integration event of any codeunit of Base Application is called as the subscriber that names the codeunit is, in the same order, with the same var parameters (al-vm `events::by_id_codeunit::microsoft_event`): the compiler writes the object id for either form, and the codeunit's number is no fact of the rule. Covered, each fact by equality: the publisher is a codeunit of Base Application (its app id); the event is declared there as IntegrationEvent with IncludeSender false, GlobalVarAccess false and not isolated; the subscriber is static (not `EventSubscriberInstance = Manual`), in the app under test or in a dependency app, with any of the four pairs of SkipOnMissingLicense and SkipOnMissingPermission. Format Address with equal flags stays `by-id-format-address`. Not served, so refused: a manual subscriber, a BusinessEvent, IncludeSender, GlobalVarAccess or an isolated event, and another Microsoft app's codeunit. A subscriber the user may not execute refuses as the name form does. Served only while a [Test] method of a test codeunit runs, which includes all code the method calls and the worker of a page background task it enqueues (that a static subscriber answers in the worker is measured for the name form, corpus:"PBT Child Session Tests"/EnqueueBackgroundTask_Worker_AutomaticSubscriberAnswers): raised from install code, from the code that opens the company and sets WorkDate, from the test runner's own code and triggers, from the test codeunit's OnRun, from the GetTestCase of a test data source, in a started session, or inside a test method from a CaptionClass (of a table field or of a page control), a DataCaptionExpression, the OnAfterGetCurrRecord of the refresh of an empty new-row line (assumption `new-line-empty-refresh-without-get-record`) or the OnDelete of a DeleteAll that releases the media of the rows as one statement, the event refuses as one of an unmeasured shape does (al-vm `events/during_test.rs`, al-runner issue 12997)."#,
    tests: "No Microsoft test. Corpus PR 3273 measures codeunits 415, 414 and 365; the reporter of al-runner issue 12978 read the same results on a local BC of the 28 series. A standalone app on a local BC of the 28 series gave each subscriber once, by id and by name, in codeunit id order, for events of codeunits 415, 414, 365, 5402 and 368.",
    probe: "Corpus PR 3273 (commit fa7050b06): tests/al-language/events/subscriber-by-id/SbrReleaseDocumentTests.al, codeunit \"LT SBR Release Tests\". Not measured: a manual subscriber, a BusinessEvent, IncludeSender, GlobalVarAccess or an isolated event, a missing license.",
    awaiting: Awaiting {
        issues: &[12978, 12997],
        cases: &[
            r#"corpus-pr3273:"LT SBR Release Tests"/Purchase_BeforeReopen_AllSubscribersOnce"#,
            r#"corpus-pr3273:"LT SBR Release Tests"/Purchase_AfterRelease_AllSubscribersOnce"#,
            r#"corpus-pr3273:"LT SBR Release Tests"/Sales_BeforeReopen_AllSubscribersOnce"#,
            r#"corpus-pr3273:"LT SBR Release Tests"/Sales_AfterRelease_AllSubscribersOnce"#,
            r#"corpus-pr3273:"LT SBR Release Tests"/FormatAddress_Before_AllSubscribersOnce"#,
        ],
        since: "2027-01-01",
    },
}
