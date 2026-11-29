InstallCompanyTriggersAllApps => {
    id: "install-company-triggers-all-apps",
    assumed: "In the install session of an app under test, and of a partner dependency app with per-company install code (installed after every Microsoft app), Company Triggers OnCompanyOpen and then OnCompanyOpenCompleted reach the subscribers of every app installed before it and of the app itself, each event in ascending codeunit id, before that company's install routines (owner decision 2026-10-19, ADR-046 amendment 1, A4 item 4). For an app under test the apps installed before it are the dependency apps (Microsoft's included) and the apps under test before it; for a partner dependency app, Microsoft's apps and the partner apps it depends on. Pinned only for the subscribers of the app being installed (record/BfInstallTests.al:125-140). A test that reads a table those other subscribers write, or one written by a per-company install routine that reads such a table or shares a SingleInstance codeunit with them, is a flagged pass.",
    tests: "No Microsoft test: owner decision for partner apps whose per-company install routine reads a table a dependency app's Company Triggers subscriber writes (a reporter's suite: 126 tests refused before).",
    probe: "Corpus PR 1589 (merged, not pinned), install-upgrade/IsInstallSessionTests.al: per company the main app's install session raises OnAfterInitialization, OnCompanyOpen, OnAfterLogin and OnCompanyOpenCompleted before its install code (:65; System Application's subscribers raise the two login events), and a Company Triggers subscriber of XApp A, installed earlier, runs there (:89). Still to measure: a partner dependency app's own install session with a subscriber of another app installed before it, and an app with Company Triggers subscribers and no install code.",
    awaiting: Awaiting {
        issues: &[9470],
        files: &["tests/al-language/install-upgrade/IsInstallSessionTests.al"],
        since: "2026-11-29",
    },
}
