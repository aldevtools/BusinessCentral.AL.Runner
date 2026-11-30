InstallPlatformTablesAsSession => {
    id: "install-platform-tables-as-session",
    assumed: "A read of AllObj (2000000038), AllObjWithCaption (2000000058), CodeUnit Metadata (2000000137) or Feature Key (2000000211) in an app's install session (its install code per company or per database, and every subscriber that runs in that session; al-vm `Session::set_installing_app` names the app) sees the test session's rows with the test session's values in every column, for every object type and row kind, by any read method (Get, the Find methods and Next, Count, IsEmpty) and with filters on any column, except that the rows of an app not installed yet are not there (al-vm platform/install_reads.rs; owner decision 2026-11-30, ADR-079 amendment 3). An app with no dependency path to the installing app and no known install order counts as installed before it, and a read that keeps one of its rows notes that app to the install footprint, so the order proof runs the other order too. Every read of the four tables in such a session rests on it, also one that finds no row. Not this assumption's: a read whose key or filters keep a row whose values are not known, and a Feature Key read once a Modify of Enabled stored a row (`feature-key-enabled-modify`); both keep the runner's answer outside an install session. Not reached: an app published but not installed and upgrade code (the runner installs every app it loads and runs no upgrade trigger).",
    tests: "No Microsoft test. Measured parts, none in the pinned corpus yet: corpus PR 1608 (merged as 047751c5, green on the CI legs of all three majors), corpus PR 1730 (merged as 8fe5cc2a, 12 of 12 green on local containers of majors 27, 28 and 29), corpus PR 1752 (open, 9 of 9 on its CI leg of the newest major), corpus PR 1756 (open, green on its CI legs of all three majors, run 46457723731). The rest (every other object type and column of AllObj and AllObjWithCaption, CodeUnit Metadata rows of an app with no known install order) is the owner's default of 2026-11-30 (al-runner issue 6924); the probe of a Codeunit row read by CalcFields in install code is being written.",
    probe: "Corpus PR 1608, tests/al-language/install-upgrade/install-triggers/Y79InstallUnrelated.al AoCheck (:751-797) through AllObjInstall_A/B/D_db and _co (:826-859): which AllObj and AllObjWithCaption rows the installs of A, B and D see (B and D have no dependency path; CI installs A, D, B). Corpus PR 1756, AllObjInstallColumns.al (codeunit 94706): every column of the Table and TableData rows against the test session. Corpus PR 1730, CmFkInstallTests.al (codeunit 75664) CmFk_InstallA/B/D_PerCompany (:425, :473, :523) and _PerDatabase (:449, :498, :548): the CodeUnit Metadata rows and the Feature Key rows. Corpus PR 1752, CmFkInstallUnmeasured.al (codeunit 75665): the other CodeUnit Metadata and Feature Key columns, read and as filters. To write (pending, no pull request yet): in the install code of two apps with no dependency path, a lookup FlowField on AllObjWithCaption \"Object Caption\" of a Codeunit row read by CalcFields, of the installing app's codeunit and of the other app's codeunit, against the test session.",
    awaiting: Awaiting {
        issues: &[6924, 9807],
        cases: &[
            r#"corpus-pr1608:"LT Y79 Install Unrelated"/AllObjInstall_A_db"#,
            r#"corpus-pr1608:"LT Y79 Install Unrelated"/AllObjInstall_A_co"#,
            r#"corpus-pr1608:"LT Y79 Install Unrelated"/AllObjInstall_B_db"#,
            r#"corpus-pr1608:"LT Y79 Install Unrelated"/AllObjInstall_B_co"#,
            r#"corpus-pr1608:"LT Y79 Install Unrelated"/AllObjInstall_D_db"#,
            r#"corpus-pr1608:"LT Y79 Install Unrelated"/AllObjInstall_D_co"#,
            r#"corpus-pr1756:"LT AllObj Install Columns""#,
            r#"corpus-pr1730:"LT CMFK Install Tests""#,
            r#"corpus-pr1752:"LT CMFK Unmeasured Tests""#,
            "no-open-probe:InstallPlatformTablesCodeunitCaption",
        ],
        since: "2026-11-30",
    },
}
