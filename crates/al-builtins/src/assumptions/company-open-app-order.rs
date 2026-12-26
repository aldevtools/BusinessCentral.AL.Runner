CompanyOpenAppOrder => {
    id: "company-open-app-order",
    assumed: r#"When the test session opens its company, the subscribers of the Company Triggers event OnCompanyOpen, and in the same way those of OnCompanyOpenCompleted, that belong to one app run after those of the apps it depends on, directly or through other apps, whatever the ids of their codeunits (`open_order_apps::by_dependencies`). This also holds when the same event has subscribers of apps without a relation to them, and when a dependency app holds one of the subscribers. Two subscribers that no dependency orders keep their order by codeunit id where the dependencies of the others allow it. The mark is on what the first step out of its place by codeunit id writes and on what every step after it writes, of both events: a test carries it when it sees one of these writes. Not marked: the order of apps under test that all depend on one another in a chain, when every other subscriber of the event keeps its place and none of a dependency app runs between them."#,
    tests: "None known: no Microsoft test reads the order of the company-open subscribers of two apps.",
    probe: "Corpus PR 2092 (merged), codeunit \"LT SBC Codeunit Tests\", SystemInitialization_Login_Sequence: XApp A, B, C and the test app, each depending on the one before, for both events, while XApp D, which has no relation to B, subscribes to OnCompanyOpen too. Corpus PR 2655 (merged), codeunit \"LT COS Tests\": the same order in a started session, where the codeunit of XApp A has a higher id than the one of the app that depends on it. No cell reads the place of XApp D, the order of two apps without a relation, or the place of a subscriber of Microsoft's apps.",
    awaiting: Awaiting {
        issues: &[11570, 12125],
        cases: &[
            r#"corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_Sequence"#,
            r#"corpus-pr2655:"LT COS Tests""#,
        ],
        since: "2026-12-26",
    },
}
