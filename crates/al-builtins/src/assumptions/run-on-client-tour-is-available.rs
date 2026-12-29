RunOnClientTourIsAvailable => {
    id: "run-on-client-tour-is-available",
    assumed: "In a test session, the static `IsAvailable()` without arguments of `Microsoft.Dynamics.Nav.Client.Capabilities.Tour` on a `[RunOnClient]` variable answers No, as on the other client feature types. Measured on a local variable of a codeunit and on a global `[WithEvents]` variable of a page with the triggers `TourEnded` and `SpotlightTourEnded`; neither trigger runs. Assumed for a `[RunOnClient]` variable of any other object or declaration, as for the other client feature types. Every other member of the variable keeps its refusal or error (al-sema `lower/dotnet.rs`).",
    tests: "No Microsoft test. Al-runner issue 12430: System Application's page 1990 \"Checklist Banner\" calls it in OnOpenPage, so a page that holds the part is refused.",
    probe: "Corpus PR 3036 (open): codeunit 99490 \"LT BG RunOnClient\", the two Tour tests, measured by its CI on BC 27.5, 28.5 and 29.0.",
    awaiting: Awaiting {
        issues: &[12430],
        cases: &[
            r#"corpus-pr3036:"LT BG RunOnClient"/BG_RunOnClient_Tour_IsAvailable_IsNo"#,
            r#"corpus-pr3036:"LT BG RunOnClient"/BG_RunOnClient_TourPageWithTriggers_OpensAndNoTriggerRuns"#,
        ],
        since: "2026-12-29",
    },
}
