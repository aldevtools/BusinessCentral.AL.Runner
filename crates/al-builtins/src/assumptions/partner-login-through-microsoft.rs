PartnerLoginThroughMicrosoft => {
    id: "partner-login-through-microsoft",
    assumed: "In the test session (a client, not RequiredTestIsolation = Disabled), an app of another publisher than Microsoft that is a dependency app subscribes to \"System Initialization\".OnAfterLogin and binds manual subscriber codeunits there, and a SingleInstance codeunit keeps the binding: it is the bound instance or reaches it, at any depth and in arrays (al-vm `partner_bindings.rs`). The test session keeps such a binding. Where it has another shape than the one of corpus:\"LT LW Login Wrapper A\"/ManualWrappers_AfterLogin (one subscriber codeunit and one Boolean), every call of the bound subscriber carries this entry: each live instance is called once per raise in binding order and keeps its globals, UnbindSubscription ends it, and a later test codeunit goes on with the same instance (in the default order each test codeunit has its own login, so there the globals start again). BindSubscription or UnbindSubscription of a kept instance of another shape in a test carries it too. No pin has a call during the login: from the first partner login subscriber to the end of the login, every call of a manual subscriber whose binding the login keeps carries this entry, in the pinned shape too (the call flags every test that login is for, also one that never reaches the subscriber), and so does a second BindSubscription or an UnbindSubscription of such an instance there, also inside the subscriber that bound it. Measured on a local BC of the 28 series and written as corpus PR 3138 (open), \"LT LB Login Binding A\" and \"LT LB Login Binding B\".",
    tests: "No Microsoft test. Outside reports in al-runner issue 10624.",
    probe: "Corpus PR 3138 (aldevtools/BusinessCentral.AL.Language.Tests, open), measured on a local BC of the 28 series: \"LT LB Login Binding A\"/HolderShapes_EventsOnly (holder shapes and apps), BoundInstances_ReadThenChange and BoundInstances_NextTest (two instances, SingleInstance, array, one level deeper, kept state), Unbind_EndsTheBinding, and \"LT LB Login Binding B\" (the next test codeunit).",
    awaiting: Awaiting {
        issues: &[10624],
        cases: &[
            r#"corpus-pr3138:"LT LB Login Binding A""#,
            r#"corpus-pr3138:"LT LB Login Binding B""#,
        ],
        since: "2026-12-31",
    },
}
