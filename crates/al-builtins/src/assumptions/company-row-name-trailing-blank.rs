CompanyRowNameTrailingBlank => {
    id: "company-row-name-trailing-blank",
    assumed: "A Delete or a Rename of a Company row whose Name in the record buffer has trailing blanks acts on the company of the name without them: its data goes with the delete and moves with the rename. BC was measured with Delete() and Rename without triggers, in the test session, on a company that AL code made. The test session's own company under such a name is not measured: its data stays where it is.",
    tests: "None known: no Microsoft test names a company with trailing blanks.",
    probe: "Open corpus PR 3235, tests/al-language/datatypes/record/changecompany/TestCompanyNameTrailingBlankContracts.al, codeunit \"Probe Chg Company Blank Name\", measured on the 28 series, minor 5. Still to measure: the test session's own company.",
    awaiting: Awaiting {
        issues: &[12177],
        cases: &[r#"corpus-pr3235:"Probe Chg Company Blank Name""#],
        since: "2027-01-01",
    },
}
