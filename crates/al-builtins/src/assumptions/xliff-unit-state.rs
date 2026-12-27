XliffUnitState => {
    id: "xliff-unit-state",
    assumed: "A unit of a translation file whose `<target>` has a `state` attribute (`translated`, `needs-translation`, `final`, ...) gives its target, as a unit without a state does (pinned without a state by corpus:\"LT TA Xliff Tests\"/TA_Label_Text; ADR-053 decision 1 ignores the state). Every unit of Microsoft's translation files has `state=\"translated\"`.",
    tests: "No Microsoft test. Outside reports: Base Application Labels under GlobalLanguage 2067 and 1031 read from the localized Base Application's translation file (al-runner issues 6924 and 7361); their tests pass on real BC. SShadowS's real-BC reading in al-runner issue 9625 (seven state values and no state give the target).",
    probe: "Corpus PR 1947, localization/app-xliff/XliffUnitState.al:85-95 Xliff_TargetState_EveryValue_Nl: under GlobalLanguage 1043 a unit gives its target for each of the ten XLIFF 1.2 state values and without a state (local BC of each supported major, then the corpus case in corpus CI).",
    awaiting: Awaiting {
        issues: &[6924, 7361, 9625],
        cases: &[
            r#"corpus-pr1947:"XUS Unit State Tests"/Xliff_TargetState_EveryValue_Nl"#,
        ],
        since: "2026-12-04",
    },
}
