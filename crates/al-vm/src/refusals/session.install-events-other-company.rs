SESSION_INSTALL_EVENTS_OTHER_COMPANY => {
    key: "session.install-events-other-company",
    probe: Issue {
        repo: Runner,
        number: 9470,
        what: "under --companies without backup data, a dependency app's Company Triggers subscribers (System Application's raise OnAfterInitialization and OnAfterLogin) run only in the session company; corpus PR 1589 (IsInstallSessionTests.al:65) measures them in every company, and serving that needs ADR-046 decision 5 changed (owner decision 2026-11-29: refuse the tables of the apps under test whose rows there depend on those subscribers)",
    },
}
