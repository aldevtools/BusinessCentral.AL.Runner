CompanyOpenOrderAcrossApps => {
    id: "company-open-order-across-apps",
    assumed: r#"When the test session opens the company, the Company Triggers OnCompanyOpen subscribers, and then the OnCompanyOpenCompleted ones, of the apps under test run app by app in dependency order, the subscribers of one app in ascending codeunit id (al-testrun `open_order_apps::by_dependencies`, called by `install::open_order` for the test session's company). Covered, each fact by equality: every pair of the apps under test that hold such subscribers depends on one another (a chain: one of the two depends on the other), which is checked on the apps' dependencies (`AppGraph::answer`, so an implied dependency that decides it marks `application-floor-implies-dependencies`). Not served, so they keep the order by codeunit id: apps under test of which two do not depend on one another, every subscriber of a dependency app (Microsoft's apps) and the places of System Application's two raises (the login), and the install session's companies (assumption `install-company-triggers-all-apps`). A subscriber that runs at another place than in the order by codeunit id carries this mark to the tests that see what it wrote (the tables it changed, the globals of a SingleInstance codeunit it changed; al-testrun `company_open_marks::Followed`), and to every test where it changed state a read cannot be followed to."#,
    tests: "No Microsoft test. Corpus PR 2092's local runs on every BC major the runtime is verified against: XApp A, B, C and the app under test, which depend on each other in that order, are called in that order at OnCompanyOpen and OnCompanyOpenCompleted, although B, A and the app under test hold subscriber codeunits with lower ids than C's.",
    probe: "Corpus PR 2092 (merged on the corpus master, not pinned yet): tests/al-language/events/subscriber-by-id/SbiCodeunitTests.al, codeunit \"LT SBC Codeunit Tests\": SystemInitialization_Login_Sequence :149, SystemInitialization_Login_SameAfterTests :168 (subscribers: SbiCodeunitXaSubs.al, SbiCodeunitXbSubs.al, SbiCodeunitXcSubs.al, SbiCodeunitSubs.al). Not measured: apps under test that do not depend on one another, a dependency app's subscriber among them, whether BC orders the apps by dependency or by publication, the install session.",
    awaiting: Awaiting {
        issues: &[8470, 10531],
        cases: &[
            r#"corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_Sequence"#,
            r#"corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_SameAfterTests"#,
        ],
        since: "2026-12-21",
    },
}
