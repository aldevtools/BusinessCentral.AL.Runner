ApplicationFloorImpliesDependencies => {
    id: "application-floor-implies-dependencies",
    assumed: "A corpus app whose app.json sets `platform` and `application` and declares no dependencies sees the apps the `Application` aggregate of the run's build depends on (Base Application, System Application, and Business Foundation where the build has it) and System without declaring them, as a dependency package already does (al-deps `Loaded::add_implied_dependencies`). Only this form gets them (al-testrun `Dependencies::add_implied_to_folders`, the form corpus PR 1843 measures); every other corpus app keeps its declared dependencies. A test is flagged only where an answer it uses differs without the implied dependencies: every test of a corpus run when a visibility test of the compile rested on an app such an app sees only through one (al-sema `workspace/implied_use.rs`); at run time, a test that uses an answer of al-vm `app_graph.rs` (the order of an event's subscribers across apps, BC's visit order of apps, `ModuleInfo.Dependencies`, a name looked up from an app, a module lookup by id, an xRec placement cell, a partner login replay) that differs without them; for the install order (al-testrun `install::implied_install_apps`, compared once per run and order), every test of an app whose place in the install order or partner dependencies differ without them, and every test that touches a table the install code of such an app changes or loads. Every other test runs with the answers its declared dependencies give, and is not flagged. An al-runner app keeps the rule it had before this entry and carries no id.",
    tests: "No Microsoft test for a workspace app. Microsoft's Tests-TestLibraries package (application floor, no Base Application declared) compiles against Base Application in every build (al-testrun deps test `a_dependency_package_with_an_application_floor_sees_the_application`).",
    probe: "Fixture XApp P sets `platform` and `application` and no dependencies; its Sales Line and Customer table extensions, codeunits with TableNo Customer and an event subscriber on Customer run from test codeunit 54410 through Codeunit.Run of a bridge (corpus PR 1843, tests/al-language-xapp-p/app.json, tests/al-language/table-objects/extensions/xrec-insert-delete/XRecLayoutTests.al). Every BC version of the corpus CI passes all 83 tests.",
    awaiting: Awaiting {
        issues: &[10028],
        cases: &[
            r#"corpus-pr1843:"LT WXL Layout Tests"/A_P_Modify"#,
            r#"corpus-pr1843:"LT WXL Layout Tests"/A_P_ModifyProcAssigns"#,
        ],
        since: "2026-12-02",
    },
}
