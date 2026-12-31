StartedSessionOtherCompany => {
    id: "started-session-other-company",
    assumed: "Under Disabled test isolation, StartSession of the test session with a codeunit and the name of another company that the run declares, without a Record or a Timeout, starts the session in that company: CompanyName answers it in the company-open subscribers and in the codeunit, the records of the session work in it, and the company-open subscribers run in the same order as in the company of the test, before the codeunit. StartSession returns true. WorkDate, GlobalLanguage, GuiAllowed, CurrentClientType and ApplicationArea are those started-session-host-values states. Still refused: a Record or a Timeout, a company that AL code made, a name that is no company, a start into another company from a started session, any start from a session in another company, and such a session that fails with an error or whose company open al-runner does not serve.",
    tests: "None known: no Microsoft test starts a session in another company.",
    probe: "Open corpus PR 2924, tests/al-language/session/started-session-host-values/StartedSessionHostValuesTests.al, codeunit \"LT SHV Tests\", the cases OTHERCOMP and VARCOMP, and open corpus PR 2935, CompanyOpenAppOrderOtherCompanyTests.Codeunit.al, codeunit \"LT CO App Order Other Co Tests\", both measured on the 28 series, minor 5. Still to measure: every shape named above as refused.",
    awaiting: Awaiting {
        issues: &[12177],
        cases: &[
            r#"corpus-pr2924:"LT SHV Tests""#,
            r#"corpus-pr2935:"LT CO App Order Other Co Tests""#,
        ],
        since: "2026-12-31",
    },
}
