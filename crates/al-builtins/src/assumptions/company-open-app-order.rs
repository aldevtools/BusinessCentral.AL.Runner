CompanyOpenAppOrder => {
    id: "company-open-app-order",
    assumed: r#"When the test session opens its company, the subscribers of the Company Triggers event OnCompanyOpen, and in the same way those of OnCompanyOpenCompleted, run in this order (`open_order_apps::by_apps`): Microsoft's subscriber first, which is System Application's; then the apps in ascending app id compared as text, each app's dependencies, also taken in ascending app id, before it; inside one app by codeunit id. A session StartSession starts has the same order for the apps it raises the events to (marked there by `started-session-company-open`). Measured, on the 27, 28 and 29 series and in the test session only: two or more apps without a relation, a chain that runs where its last app's id puts it, two dependencies of one app declared against their id order, two codeunits of one app, and System Application's subscriber before an app that does not depend on it and whose id sorts before its own. Not measured: an app without a subscriber that brings a dependency with a subscriber forward (walked as for any other event), and a subscriber of another app of Microsoft's (none of the artifact measured has one; it is ordered by its app id). The mark is on what the first step out of its place by codeunit id writes and on what every step after it writes, of both events: a test carries it when it sees one of these writes. Not marked: the order of apps under test that all depend on one another in a chain, when every other subscriber of the event keeps its place and none of a dependency app runs between them. It goes away with the pin of corpus PRs 2092, 2655 and 2935."#,
    tests: "None known: no Microsoft test reads the order of the company-open subscribers of two apps.",
    probe: "Open corpus PR 2935, tests/al-language/events/subscriber-order/CompanyOpenAppOrderTests.Codeunit.al, codeunit \"LT CO App Order Tests\" (both events): OnCompanyOpenRunsAllAppsInOneFixedOrder, OnCompanyOpenCompletedRunsAllAppsInTheSameOrder, MicrosoftSubscriberRunsBeforeOtherApps, IndependentAppsRunByAppIdAsText, DependenciesRunBeforeTheAppThatNeedsThem, DependenciesRunByAppIdNotByDeclaration, CodeunitsOfOneAppRunByCodeunitId. Its order was measured with standalone apps that carry the same app ids and dependencies; the PR has no CI result yet. Corpus PR 2092 (merged), codeunit \"LT SBC Codeunit Tests\", SystemInitialization_Login_Sequence: a chain of four apps, both events. Corpus PR 2655 (merged), codeunit \"LT COS Tests\": the same chain in a started session.",
    awaiting: Awaiting {
        issues: &[11570, 12125],
        cases: &[
            r#"corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_Sequence"#,
            r#"corpus-pr2655:"LT COS Tests""#,
            r#"corpus-pr2935:"LT CO App Order Tests""#,
        ],
        since: "2026-12-26",
    },
}
