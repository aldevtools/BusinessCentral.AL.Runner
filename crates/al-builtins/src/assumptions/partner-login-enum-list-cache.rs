PartnerLoginEnumListCache => {
    id: "partner-login-enum-list-cache",
    assumed: "In the test session, a SingleInstance codeunit of a partner dependency app that a \"System Initialization\".OnAfterLogin subscriber of the same app changed keeps what that login left, for every later read, also in globals of type List of [Enum] (al-testrun `login_enum_list_cache.rs` `measured`, called by `partner_login.rs` `kept`). Covered: no earlier login subscriber changed the codeunit; every global of the codeunit is a Boolean, a Label declared with Locked = true, or a List of [Enum] of an enum of the codeunit's own app that no enumextension of the run extends, and at least one is such a List; the raise watch saw each changed global change outside any Global Triggers raise only. Every read of one of its globals marks this entry. Not covered, judged by the other rules of `kept` as before: a global of another type next to the lists, a List of an enum of another app, a List of an enum that an enumextension extends, a change in a Global Triggers raise, a codeunit of another app than the subscriber's, a second login subscriber that changed it.",
    tests: "No Microsoft test. Outside report (al-runner issue 9699): about 2,000 tests of the NP Retail partner suite are not run, because its license area filter cache is changed this way at login and the tests read it.",
    probe: r#"Corpus branch probe-login-cache-unchanged-list-9699 (aldevtools/BusinessCentral.AL.Language.Tests), local commit cd31ca222, not yet pushed and no pull request yet (corpus CI was at its limit): corpus-branch:"LT UL Login Unchanged A"/UlA_T1_FirstRead_ThenAdd (UlLoginUnchangedListTests.al:21, cells Filter and Filled: "LT UL XA Filter" 98921 of UlXaLoginUnchangedList.al:34, the login sets Decided and leaves both lists untouched; "LT UL XA Filled" 98922 (:117), the login fills both lists), corpus-branch:"LT UL Login Unchanged A"/UlA_T2_AfterAdd (:50) and corpus-branch:"LT UL Login Unchanged B"/UlB_T1_SecondCodeunit (:83). Observed on a local BC of each of the three supported majors with the same values on all three; the asserting form passes 3 of 3 on each."#,
    awaiting: Awaiting {
        issues: &[9699],
        files: &[
            "tests/al-language/events/platform-triggers/UlLoginUnchangedListTests.al",
            "tests/al-language-xapp-a/UlXaLoginUnchangedList.al",
        ],
        since: "2026-11-29",
    },
}
