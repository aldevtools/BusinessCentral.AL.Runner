ModuleDependenciesDeclaredAndApplication => {
    id: "module-dependencies-declared-and-application",
    assumed: "`ModuleInfo.Dependencies` of an app whose manifest sets `platform` lists the dependencies the manifest declares, plus Application when it also sets `application`, in ascending app id: never a dependency a floor implies, never a dependency's own dependencies (al-vm module_dependencies.rs). Pinned for the app under test with both floors and declared dependencies: the eight declared apps and Application (corpus:\"PA Misc Contracts\"/ModuleInfo_CurrentModule, GetCurrentModuleInfo; that case reads each app under its own key, so the order is measured by corpus PR 1947 corpus:\"PA Misc Contracts\"/ErrorInfo_CreateOverloads and kept from the sort the list had before this entry). This entry covers the other cells with a `platform` floor: both floors with nothing declared, a `platform` floor alone with or without declared dependencies, and a dependency package (not the app under test) with both floors and declared dependencies. An app without a `platform` floor, or whose manifest was not read, keeps the list it had before this entry and carries no id.",
    tests: "No Microsoft test. Outside reporter's measurement (al-runner issue 10062, SShadowS): `application` with nothing declared gives Application, `application` with System Application gives System Application and Application, `application` with Base Application gives Base Application and Application, `platform` alone with nothing declared gives none, `platform` alone with System Application gives System Application.",
    probe: "Corpus master, merged but not pinned (tests/al-language-implied-app/ImpliedAppTests.al:31 Deps_A_ModuleInfoList, fixture A: `platform` alone, System Application declared; :101 Deps_P_ModuleInfoList, fixture P: both floors, nothing declared), and corpus PR 1947 (:373 Deps_U_ModuleInfoList, fixture U: `platform` alone, nothing declared; :345 and :359 fixtures S and T, both floors with System Application or Base Application, the pinned form). Local BC of each supported major agrees with the reporter.",
    awaiting: Awaiting {
        issues: &[10062],
        cases: &[
            r#"corpus-pr1947:"IA Implied App Tests"/Deps_S_ModuleInfoList"#,
            r#"corpus-pr1947:"IA Implied App Tests"/Deps_T_ModuleInfoList"#,
            r#"corpus-pr1947:"IA Implied App Tests"/Deps_U_ModuleInfoList"#,
        ],
        since: "2026-12-04",
    },
}
