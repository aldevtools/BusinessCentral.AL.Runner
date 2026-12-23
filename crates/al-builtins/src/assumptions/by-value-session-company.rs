ByValueSessionCompany => {
    id: "by-value-session-company",
    assumed: "A record that stands in another company than the session company after ChangeCompany, handed by value to a parameter of a called procedure, gives the parameter a copy that stands in the session company: CurrentCompany answers it, and Get, Find, Count, Modify, Delete, Insert and ModifyAll of the copy run on its rows. The procedure may be of any object, also reached through an interface or as a TryFunction; the parameter may be a Record, an array of records or a temporary record. The copy has no filters, the primary key ascending, no marks and MarkedOnly off. A field the caller did not load with SetLoadFields is loaded on the copy with the default of its type. The caller keeps its company. A RecordRef parameter, a var parameter and Codeunit.Run keep the caller's company. A Variant parameter is left as it is: RecordRef.GetTable of it drops the company anyway. StartSession and the copy an event subscriber gets are not measured here and keep their own rule. The id is recorded only where the move can be seen: a record method on the copy, or on a copy made from it, other than the field reads and name lookups, a Copy, CopyFilters or CopyLinks that takes it, or at the hand-off when a field was not loaded.",
    tests: "al-runner issue 11257. Corpus PR 2441 (aldevtools/BusinessCentral.AL.Language.Tests, open), record/filters/ByValueRecordView.al: CurrentCompany of the copy and of a RecordRef after GetTable for many caller views, and the row a Modify after Get changes. Corpus PR 2591 (open), record/filters/ByValueCompanyRoutes.al: the call routes, temporary records, filters, order, marks, fields not loaded, and Modify, Delete, Insert and ModifyAll on the copy; its cells were measured on a local Business Central as a standalone app.",
    probe: "record/filters/ByValueRecordView.al of corpus PR 2441 (open) and record/filters/ByValueCompanyRoutes.al of corpus PR 2591 (open). Still to measure: StartSession.",
    awaiting: Awaiting {
        issues: &[11257],
        cases: &[
            r#"corpus-pr2441:"BVV Company Tests"/ByValue_CurrentCompany_CallerInOtherCompany_AnswersSessionCompanyExceptRecordRefParameter"#,
            r#"corpus-pr2591:"BYC Company Route Tests"/ByValueCopy_CallerInOtherCompany_StandsInSessionCompanyOnEveryCallRoute"#,
            r#"corpus-pr2591:"BYC Company Route Tests"/ByValueCopy_TemporaryRecords_CopyStandsInSessionCompany"#,
            r#"corpus-pr2591:"BYC Company Route Tests"/ByValueCopy_CallerInOtherCompany_HasNoFiltersMarksOrLoadFields"#,
            r#"corpus-pr2591:"BYC Company Route Tests"/ByValueCopy_CallerInOtherCompany_WritesChangeSessionCompanyRows"#,
        ],
        since: "2026-12-23",
    },
}
