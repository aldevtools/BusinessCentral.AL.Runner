ByIdCodeunitFromInstall => {
    id: "by-id-codeunit-from-install",
    assumed: r#"A bare-id subscriber to a codeunit event in a shape of `by-id-format-address`, `by-id-system-initialization`, `by-id-dependency-codeunit` or `by-id-base-application-codeunit` that install code of an app under test reaches (OnInstallAppPerCompany or OnInstallAppPerDatabase, or a subscriber they set off) is called as the subscriber that names the codeunit is. Corpus PR 2092 measured those events raised during a test only. The tables that subscriber and the subscribers it reaches insert into, modify, rename or delete from (`write_reach::tables_changed_or_loaded`) mark a test that touches them (al-testrun `install::assume_by_id_install_tables`, al-vm `Registry::is_by_id_codeunit`). Every other raise of such an event from install code keeps main's answer."#,
    tests: "No Microsoft test, no corpus probe. A standalone app on a local BC of the 28 series gave the same calls by id and by name for events of Base Application codeunits 414 and 368 raised from OnInstallAppPerCompany and (414) OnInstallAppPerDatabase, subscribers in the app under test.",
    probe: "Wanted: the codeunit shapes of corpus PR 2092 (a dependency app's own IntegrationEvent and BusinessEvent, Format Address 365, System Initialization 150) raised from OnInstallAppPerCompany and from OnInstallAppPerDatabase code of the app under test, by id and by name, with a subscriber in the app under test and in a dependency app, asserted by a log table read in a test. Not written.",
    awaiting: Awaiting {
        issues: &[10531, 12978],
        cases: &["no-open-probe:ByIdCodeunitFromInstall"],
        since: "2026-12-20",
    },
}
