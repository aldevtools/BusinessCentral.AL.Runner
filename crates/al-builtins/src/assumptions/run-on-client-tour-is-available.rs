RunOnClientTourIsAvailable => {
    id: "run-on-client-tour-is-available",
    assumed: "In a test session, the static `IsAvailable()` without arguments of `Microsoft.Dynamics.Nav.Client.Capabilities.Tour` on a `[RunOnClient]` variable answers No, as on the other client feature types. Served for two declarations, the measured ones: a local variable of a codeunit, and a global `[WithEvents]` variable of a page with both triggers `TourEnded` and `SpotlightTourEnded`, where neither trigger runs. Every other declaration, route and member keeps its refusal or error (al-sema `lower/dotnet.rs`).",
    tests: "No Microsoft test. Al-runner issue 12430: System Application's page 1990 \"Checklist Banner\" calls it in OnOpenPage, so a page that holds the part is refused.",
    probe: "Corpus PR 3036 (open): codeunit 99490 \"LT BG RunOnClient\", the two Tour tests, and codeunit 81351 \"LT BG Role Center Open\" (a page that holds the part opens), measured by its CI on BC 27.5, 28.5 and 29.0.",
    awaiting: Awaiting {
        issues: &[12430],
        cases: &[
            r#"corpus-pr3036:"LT BG Role Center Open"/BG_TestPage_HostOfChecklistBannerPart_Opens"#,
            r#"corpus-pr3036:"LT BG RunOnClient"/BG_RunOnClient_Tour_IsAvailable_IsNo"#,
            r#"corpus-pr3036:"LT BG RunOnClient"/BG_RunOnClient_TourPageWithTriggers_OpensAndNoTriggerRuns"#,
        ],
        since: "2026-12-29",
    },
}
