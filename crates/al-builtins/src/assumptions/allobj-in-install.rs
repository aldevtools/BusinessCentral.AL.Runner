AllobjInInstall => {
    id: "allobj-in-install",
    assumed: "A read of AllObj (2000000038) or AllObjWithCaption (2000000058) in an app's install session (its install code per company or per database, and every subscriber that runs in that session; al-vm `Session::set_installing_app` names the app) sees every object of the installing app and of the apps installed before it, with or without a dependency path, and no Table, TableData or Codeunit row of an app installed after it; a row it sees has the test session's App Package ID, and the rows per App Package ID are the test session's (al-vm platform/install_reads.rs `ALL_OBJ`). An app with no known install order to the installing app counts as installed before it, and the read notes that app to the install footprint, so the order proof also runs the other order. Every read of the two tables in such a session rests on it, also one that finds no row: any read method (Get, the Find methods and Next, Count, IsEmpty) with filters on Object Type, Object ID and App Package ID counts as that row set (as codeunit-metadata-in-install, owner 2026-11-30). Not this assumption's (`provider-tables-in-install-unmeasured`, the runner's answer outside an install session): a filter on any other column, a read whose key or filters could keep a row of no loaded app (the platform's objects) or a row of another object type of an app installed after the installing one, and the values of the other columns. Not reached: an app published but not installed and upgrade code (the runner installs every app it loads and runs no upgrade trigger).",
    tests: "No Microsoft test. Corpus PR 1608 (merged as 047751c5 on corpus master, not in the pinned corpus; al-runner issues 9807 and 6924): green on the corpus CI legs 27.5, 28.5 and 29.0 (observe run 46119481570, the same on all three).",
    probe: "Corpus PR 1608, tests/al-language/install-upgrade/install-triggers/Y79InstallUnrelated.al (codeunit 94170 \"LT Y79 Install Unrelated\"), fixtures tests/al-language-xapp-a/AllObjInstallXa.al (hub 94693), xapp-b/AllObjInstallXb.al and xapp-d/AllObjInstallXd.al: AoCheck (:751-797) through AllObjInstall_A/B/D_db and _co (:826-859): Get by Table, TableData and Codeunit of the installing app, of an app installed before it and of one installed after it (B and D have no dependency path to each other), in both tables; FindSet filtered on Object Type and Object ID (AllObjInstallXa.al TryPackages); Count filtered on App Package ID against the test session (TryCounts); AllObjInstall_Order (:803) and AllObjInstall_TestSession (:864).",
    awaiting: Awaiting {
        issues: &[6924, 9807],
        cases: &[
            r#"corpus-pr1608:"LT Y79 Install Unrelated"/AllObjInstall_A_db"#,
            r#"corpus-pr1608:"LT Y79 Install Unrelated"/AllObjInstall_A_co"#,
            r#"corpus-pr1608:"LT Y79 Install Unrelated"/AllObjInstall_B_db"#,
            r#"corpus-pr1608:"LT Y79 Install Unrelated"/AllObjInstall_B_co"#,
            r#"corpus-pr1608:"LT Y79 Install Unrelated"/AllObjInstall_D_db"#,
            r#"corpus-pr1608:"LT Y79 Install Unrelated"/AllObjInstall_D_co"#,
        ],
        since: "2026-11-30",
    },
}
