FeatureKeyInInstall => {
    id: "feature-key-in-install",
    assumed: "A read of Feature Key (2000000211) in an app's install session (its install code per company or per database, and every subscriber that runs in that session; al-vm `Session::set_installing_app` names the app) sees the test session's rows with the test session's Enabled values, the same in every install session whatever apps are installed (al-vm platform/install_reads.rs). Every read of the table in such a session rests on it, also one that finds no row, with filters on ID and Enabled. Not this assumption's: a filter on any other column, and the values of the other columns (Description, Learn More Link, Mandatory By, Can Try, Is One Way, Data Update Required, Mandatory By Version, Description In English), which rest on `provider-tables-in-install-unmeasured`; and a read once a Modify of Enabled stored a row (FK3, not measured); it keeps the stored-row provider (`feature-key-enabled-modify`) and the footprint of a read outside an install session (owner 2026-11-30: no new refusal of a shape that runs today).",
    tests: "No Microsoft test. Corpus PR 1730 (al-runner issue 6924): 12 of 12 green on local Business Central containers of majors 27, 28 and 29 (the latest minor of each, the CI legs).",
    probe: "Corpus PR 1730, tests/al-language/install-upgrade/install-triggers/CmFkInstallTests.al (codeunit 75664 \"LT CMFK Install Tests\"): 'feature keys vs test session' (every row's ID and Enabled against the test session) in CmFk_InstallA/B/D_PerCompany (:425, :473, :523), _PerDatabase (:449, :498, :548), CmFk_SubscriberOfA_InInstallOfA/B/D (:573, :595, :617) and every install session (:640).",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr1730:"LT CMFK Install Tests""#],
        since: "2026-11-30",
    },
}
