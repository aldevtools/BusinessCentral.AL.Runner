ByValueSessionCompany => {
    id: "by-value-session-company",
    assumed: "A record that stands in another company than the session company after ChangeCompany, handed by value to a Record parameter of a procedure of a codeunit or a table that is called by name, gives the parameter a copy that stands in the session company: CurrentCompany answers it, and Get, Find, Count and Modify of the copy run on its rows. The caller keeps its company. A temporary record given to such a parameter that is not declared temporary does the same. A RecordRef parameter and a var parameter keep the caller's company.",
    tests: "al-runner issue 11257. Corpus PR 2441 (aldevtools/BusinessCentral.AL.Language.Tests, open), record/filters/ByValueRecordView.al: CurrentCompany of the copy, of a RecordRef after GetTable and the row a Modify after Get changes.",
    probe: "record/filters/ByValueRecordView.al of corpus PR 2441 (open), codeunit BVV Company Tests. Still to measure: a page or report procedure, an interface method, an array element, a Variant, a temporary parameter, Modify, Delete and Insert on the copy without a Get, a field loaded later.",
    awaiting: Awaiting {
        issues: &[11257],
        cases: &[r#"corpus-pr2441:"BVV Company Tests"/ByValue_CurrentCompany_CallerInOtherCompany_AnswersSessionCompanyExceptRecordRefParameter"#],
        since: "2026-12-23",
    },
}
