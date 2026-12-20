ByIdDependencyCodeunit => {
    id: "by-id-dependency-codeunit",
    assumed: r#"A subscriber written with a bare object id to the own event of a codeunit of a dependency app whose publisher is not Microsoft is called as the subscriber that names the codeunit is, in the same order, with the same var parameter (al-vm `events::by_id_codeunit::dependency_event`). Covered, each fact by equality: the codeunit's own IntegrationEvent (GlobalVarAccess false, not isolated, IncludeSender true or false) or BusinessEvent (IncludeSender false, GlobalVarAccess false, not isolated); the dependency app's own subscribers and the app under test's, static ones called in the order of the name form (the dependency app's first) and a manual one only while bound; SkipOnMissingLicense and SkipOnMissingPermission equal (`false, false` or `true, true`). Not served, so they refuse: a dependency app's subscriber to the codeunit of another dependency app, mixed Skip flags, a GlobalVarAccess or isolated event. The shape is reached only where the publisher's app is a dependency app of the run (`AppInfo::dependency`); the corpus run loads XApp A, B and C as apps under test, so its cells refuse there and the entry stays. The mark is raised where the program asks for the subscribers of such an event (`Registry::is_subscribed`, `Registry::subscribers_at`); a test that reads or writes a table that install code reaches such a subscriber from is marked by `by-id-codeunit-from-install`."#,
    tests: "No Microsoft test. Corpus PR 2092's local runs on every BC major the runtime is verified against gave the same results: a subscriber that names a dependency app's codeunit by id is called exactly like the name form, in the same order, with Skip flags true, true as with false, false.",
    probe: "Corpus PR 2092 (commit bff63fcf0): tests/al-language/events/subscriber-by-id/SbiCodeunitTests.al, codeunit \"LT SBC Codeunit Tests\": Own_IntegrationEvent_Order :46, Own_BusinessEvent_Order :59, Own_IncludeSender_Order :72, Own_ManualSubscribers_BindUnbind :85. Not measured: mixed Skip flags, a dependency app's subscriber to another dependency app's codeunit, a GlobalVarAccess or isolated event.",
    awaiting: Awaiting {
        issues: &[8470, 10531],
        cases: &[
            r#"corpus-pr2092:"LT SBC Codeunit Tests"/Own_IntegrationEvent_Order"#,
            r#"corpus-pr2092:"LT SBC Codeunit Tests"/Own_BusinessEvent_Order"#,
            r#"corpus-pr2092:"LT SBC Codeunit Tests"/Own_IncludeSender_Order"#,
            r#"corpus-pr2092:"LT SBC Codeunit Tests"/Own_ManualSubscribers_BindUnbind"#,
        ],
        since: "2026-11-19",
    },
}
