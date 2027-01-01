StartedSessionOtherCompany => {
    id: "started-session-other-company",
    assumed: "Under Disabled test isolation, StartSession of the test session with a codeunit and the name of another company that the run declares, without a Record or a Timeout, starts the session in that company: CompanyName answers it in the company-open subscribers and in the codeunit, the records of the session work in it, and the company-open subscribers run in the same order as in the company of the test, before the codeunit. StartSession returns true. WorkDate, GlobalLanguage, GuiAllowed, CurrentClientType and ApplicationArea are those started-session-host-values states. SessionSettings.Company after Init names the company of the test there. A declared company that AL code deleted and inserted again takes a session in the same way; BC was measured on that shape with a company that AL code made first, which differs only in who made it first. Still refused: a Record or a Timeout, a deleted company, a company that the run does not declare and AL code made, a declared company that Database.CopyCompany made from the company of the test, a test that starts such a session and, before or after it, reads an empty ApplicationArea() itself or gets a record error with its key under a language other than 1033, itself or in a session it starts in any company (Business Central answers other values there), also a start in a later test of the same test session after such a read, and a start in a later test codeunit that begins with the data an earlier one under Disabled test isolation left after such a read, or with a login that had such a read, a name that is no company, a start into another company from a started session, any start from a session in another company, and such a session that fails with an error or whose company open al-runner does not serve.",
    tests: "None known: no Microsoft test starts a session in another company.",
    probe: "Open corpus PR 2924, tests/al-language/session/started-session-host-values/StartedSessionHostValuesTests.al, codeunit \"LT SHV Tests\", the cases OTHERCOMP and VARCOMP, and open corpus PR 2935, CompanyOpenAppOrderOtherCompanyTests.Codeunit.al, codeunit \"LT CO App Order Other Co Tests\", and open corpus PR 3187, OtherCompanySessionSweep.al, codeunit \"LT OC Session Sweep Tests\" (SessionSettings.Company) and codeunit \"LT OC Remade Company Tests\" (a company made again takes a session, a deleted one does not), all measured on the 28 series, minor 5. Still to measure: every other shape named above as refused.",
    awaiting: Awaiting {
        issues: &[12177],
        cases: &[
            r#"corpus-pr2924:"LT SHV Tests""#,
            r#"corpus-pr2935:"LT CO App Order Other Co Tests""#,
            r#"corpus-pr3187:"LT OC Session Sweep Tests""#,
            r#"corpus-pr3187:"LT OC Remade Company Tests""#,
        ],
        since: "2026-12-31",
    },
}
