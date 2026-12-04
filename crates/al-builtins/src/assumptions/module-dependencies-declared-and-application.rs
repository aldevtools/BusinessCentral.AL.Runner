ModuleDependenciesDeclaredAndApplication => {
    id: "module-dependencies-declared-and-application",
    assumed: "`ModuleInfo.Dependencies` of an app whose manifest sets `platform` lists the dependencies the manifest declares, plus Application when it also sets `application`, in ascending app id: never a dependency a floor implies, never a dependency's own dependencies (al-vm module_dependencies.rs). Pinned for both floors with declared dependencies (session-system/TestProbeSessionMiscContracts.al:507-517); this entry covers both floors with nothing declared and a `platform` floor alone, with or without declared dependencies. An app without a `platform` floor keeps the list it had before this entry and carries no id.",
    tests: "No Microsoft test. Outside reporter's measurement (al-runner issue 10062, SShadowS): four apps on a real-BC run, `application` with nothing declared gives Application, `application` with System Application gives System Application and Application, `application` with Base Application gives Base Application and Application, `platform` alone with nothing declared gives none; `platform` alone with System Application gives System Application.",
    probe: "Corpus PR 1947, tests/al-language-implied-app/ImpliedAppTests.al:345 Deps_S_ModuleInfoList, :359 Deps_T_ModuleInfoList, :373 Deps_U_ModuleInfoList (new fixtures tests/al-language-implied-s, -t, -u), with :101 Deps_P_ModuleInfoList; local BC of the three supported majors agrees with the reporter. A `platform` floor alone with a declared dependency rests on the reporter's own repro in al-runner issue 10062 (System Application declared gives one entry).",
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
