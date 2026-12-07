TransferFieldsRemovedSourceOtherApp => {
    id: "transferfields-removed-source-other-app",
    assumed: "TransferFields with a Boolean source field declared ObsoleteState = Removed and a live target field of the same number, for the cells corpus PR 1796 measured: the target field keeps its value and nothing raises. Into a Boolean field where the app of the target table depends on the app of the source table and the app that declares the target field depends on the app that declares the source field (a field of a table extension included), with default arguments, with InitPrimaryKeyFields false, and with InitPrimaryKeyFields true and SkipFieldsNotMatchingType true. Into a Boolean field, tables and fields of one app, with the same three argument forms. Into a Code[5] field, tables and fields of one app, with default arguments and with InitPrimaryKeyFields false. Every other cell keeps the answer of transferfields-removed-field, of transferfields-removed-source or main's.",
    tests: "No Microsoft test. Corpus PR 1796 (merged, not yet in the pinned corpus), record/transferfields-cross-app/TransferFieldsRemovedCrossApp.al:562-728, the same values on the three supported majors. al-runner issue 6924: the reporter's suite transfers Base Application's Sales Header, whose Boolean field 720 is removed, into a table of its own app with a live Boolean field 720.",
    probe: "Written: corpus PR 1796, record/transferfields-cross-app/TransferFieldsRemovedCrossApp.al. Measured later by transferfields-removed-source-types (corpus PR 2026): other source types across apps, apps with no dependency between them, a source app that depends on the target app, tables of one app with fields of two, a removed field of a Microsoft table. Not measured: SkipFieldsNotMatchingType true with InitPrimaryKeyFields false in the cells of this entry.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr1796:"REC TFR Removed XApp Tests""#],
        since: "2026-12-07",
    },
}
