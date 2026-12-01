TransferFieldsRemovedSource => {
    id: "transferfields-removed-source",
    assumed: "TransferFields with a source field declared ObsoleteState = Removed and a live target field of the same number, source and target fields of one app, for the cells corpus PR 1743 measured (each with its SkipFieldsNotMatchingType and InitPrimaryKeyFields): the target field keeps its value and nothing raises. Option into Option with the same members (every argument form), with the source's members and one more (default, InitPrimaryKeyFields false, InitPrimaryKeyFields false with SkipFieldsNotMatchingType true), with as many members, the first the same and every other of a name the source lacks (default, InitPrimaryKeyFields false); Option into Code[10] (default, InitPrimaryKeyFields false, InitPrimaryKeyFields false with SkipFieldsNotMatchingType true); an Enum declared Extensible = false, of the tables' app and extended by no enumextension of the run, into a field of the same Enum (every argument form); Integer into Integer and Boolean into Integer with InitPrimaryKeyFields false and SkipFieldsNotMatchingType false. Every other cell keeps the answer of transferfields-removed-field or main's.",
    tests: "No Microsoft test. Corpus PR 1743 (open), record/TransferFieldsRemovedOption.al:347-916, the same values on the three supported majors (W1).",
    probe: "Written: corpus PR 1743, record/TransferFieldsRemovedOption.al. Not measured: other member lists (the same names in another order, a partial overlap, another first member), open, undeclared, extended or other-app Enums, other Code lengths, Enums of two types, removed fields of two apps.",
    awaiting: Awaiting {
        issues: &[9782],
        cases: &[r#"corpus-pr1743:"TFO TransferFields Option""#],
        since: "2026-11-30",
    },
}
