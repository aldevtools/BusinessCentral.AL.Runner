CopilotGeoMeasuredServer => {
    id: "copilot-geo-measured-server",
    assumed: "On a run compared with the server that the pinned corpus is measured on (al-test-cli with metrics/measured-server.txt, environment SaaS), `ALCopilotFunctions.IsWithinGeo()` and `IsWithinEUDB()` of System Application's Copilot code both return false, raise no error and answer the same on every call. Every other run refuses both calls.",
    tests: "No Microsoft test. A standalone app on local BC containers of the 27 series, minor 5, the 28 series, minor 5, and the 29 series, minor 0 (2026-12-27), returned false twice in one test, again in a second test and in install code. Those containers answer 'FIN' to `ApplicationIdentifier()`. No server with another identifier was measured, also not 'NAV', which a run takes too.",
    probe: "Corpus pull request 2955 (open): the two calls in a test session, on the OnPrem DotNet app.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2955:"LT CG Copilot Geo""#],
        since: "2026-12-27",
    },
}
