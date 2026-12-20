ByIdSystemInitialization => {
    id: "by-id-system-initialization",
    assumed: r#"A subscriber of the app under test written with a bare object id to the System Application's codeunit 150 "System Initialization" (name and the System Application's app id) OnAfterInitialization or OnAfterLogin is called at the session's initialization and login as the subscriber that names the codeunit is, in the same order (al-vm `events::by_id_codeunit::microsoft_event`). Covered, each fact by equality: a static subscriber (not `EventSubscriberInstance = Manual`) of the app under test, with SkipOnMissingLicense and SkipOnMissingPermission equal (`false, false` or `true, true`). Not served, so they refuse: a dependency app's subscriber (it is raised at the login only, which the runtime models for the name form on its own terms), a manual subscriber, mixed Skip flags, any other event of the codeunit. The mark is raised where the program asks for the subscribers of such an event (`Registry::is_subscribed`, `Registry::subscribers_at`), which the session's initialization and login do before every test of a run whose app under test holds such a subscriber. The two cells that observe it also observe the order of the Company Triggers subscribers across apps, which the runtime does not give as BC does (open_order sorts by codeunit id; the cells read OnCompanyOpen of a dependency app first), so they fail and the entry stays."#,
    tests: "No Microsoft test. Corpus PR 2092's local runs on every BC major the runtime is verified against gave the same results: a subscriber that names System Initialization by id is called exactly like the name form, in the same order, with Skip flags true, true as with false, false.",
    probe: "Corpus PR 2092 (commit bff63fcf0): tests/al-language/events/subscriber-by-id/SbiCodeunitTests.al, codeunit \"LT SBC Codeunit Tests\": SystemInitialization_Login_Sequence :149, SystemInitialization_Login_SameAfterTests :168. Not measured: a manual subscriber, mixed Skip flags, a dependency app's subscriber apart from the order of the Company Triggers subscribers.",
    awaiting: Awaiting {
        issues: &[8470, 10531],
        cases: &[
            r#"corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_Sequence"#,
            r#"corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_SameAfterTests"#,
        ],
        since: "2026-11-19",
    },
}
