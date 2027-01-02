ByIdFormatAddress => {
    id: "by-id-format-address",
    assumed: r#"A subscriber written with a bare object id to Base Application's codeunit 365 "Format Address" (name and Base Application's app id) OnBeforeFormatAddr, OnFormatAddrOnAfterGetCountry and OnAfterFormatAddress is called as the subscriber that names the codeunit is, in the same order, with the same var parameters (al-vm `events::by_id_codeunit::microsoft_event`). Covered, each fact by equality: a static subscriber (not `EventSubscriberInstance = Manual`) of the app under test or of a dependency app, with SkipOnMissingLicense and SkipOnMissingPermission equal (`false, false` or `true, true`); in the corpus cells the subscribers XI, DI and CI are those of the dependency apps XApp A, B and C and AIL to ANH those of the app under test, which the corpus run loads as apps under test too. A manual subscriber refuses. Mixed Skip flags and any other integration event of the codeunit are `by-id-base-application-codeunit`. The mark is raised where the program asks for the subscribers of such an event (`Registry::is_subscribed`, `Registry::subscribers_at`); a test that reads or writes a table that install code reaches such a subscriber from is marked by `by-id-codeunit-from-install`."#,
    tests: "No Microsoft test. Corpus PR 2092's local runs on every BC major the runtime is verified against gave the same results: a subscriber that names Format Address by id is called exactly like the name form, in the same order, with Skip flags true, true as with false, false.",
    probe: "Corpus PR 2092 (commit bff63fcf0): tests/al-language/events/subscriber-by-id/SbiCodeunitTests.al, codeunit \"LT SBC Codeunit Tests\": Microsoft_FormatAddress_OneCallSequence :110, Microsoft_FormatAddress_HandledByVarParameter :128. Not measured: a manual subscriber, mixed Skip flags, the other events of the codeunit.",
    awaiting: Awaiting {
        issues: &[8470, 10531],
        cases: &[
            r#"corpus-pr2092:"LT SBC Codeunit Tests"/Microsoft_FormatAddress_OneCallSequence"#,
            r#"corpus-pr2092:"LT SBC Codeunit Tests"/Microsoft_FormatAddress_HandledByVarParameter"#,
        ],
        since: "2026-11-19",
    },
}
