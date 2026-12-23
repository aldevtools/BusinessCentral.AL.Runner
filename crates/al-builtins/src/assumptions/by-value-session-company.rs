ByValueSessionCompany => {
    id: "by-value-session-company",
    assumed: "A record that stands in another company than the session company after ChangeCompany, handed by value to a parameter of a called procedure, gives the parameter a copy that stands in the session company: CurrentCompany answers it, and Get, Find, Count, Modify, Delete, Insert and ModifyAll of the copy run on its rows. The procedure may be of any object, also reached through an interface or as a TryFunction; the parameter may be a Record, an array of records, a Variant or a temporary record. The copy has no filters, the primary key ascending, no marks and MarkedOnly off. A field the caller did not load with SetLoadFields is loaded on the copy with the default of its type. The caller keeps its company. A RecordRef parameter, a var parameter and Codeunit.Run keep the caller's company. StartSession and the copy an event subscriber gets are not measured here and keep their own rule.",
    tests: "al-runner issue 11257. Corpus PR 2441 (aldevtools/BusinessCentral.AL.Language.Tests, open), record/filters/ByValueRecordView.al: CurrentCompany of the copy, of a RecordRef after GetTable and the row a Modify after Get changes.",
    probe: "record/filters/ByValueRecordView.al of corpus PR 2441 (open), codeunit BVV Company Tests. Still to measure: StartSession.",
    awaiting: Awaiting {
        issues: &[11257],
        cases: &[r#"corpus-pr2441:"BVV Company Tests"/ByValue_CurrentCompany_CallerInOtherCompany_AnswersSessionCompanyExceptRecordRefParameter"#],
        since: "2026-12-23",
    },
}
