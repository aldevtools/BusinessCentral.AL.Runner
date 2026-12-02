ApplicationFloorImpliesDependencies => {
    id: "application-floor-implies-dependencies",
    assumed: "A workspace app whose app.json has an `application` floor sees the apps the `Application` aggregate of the run's build depends on (Base Application, System Application, and Business Foundation where the build has it) without declaring them, as a dependency package already does (al-deps `Loaded::add_implied_dependencies`). Measured form: `platform` and `application` set, `dependencies` empty (corpus PR 1843). Every test of a program in which a workspace app sees an app only through these implied dependencies is flagged (al-sema `Workspace::sees_through_application_floor`); a workspace app whose declared dependencies reach the same apps (it declares Base Application) is not. `platform` alone implies System, which every app sees already (ADR-013 decision 4).",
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
