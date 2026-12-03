TransferFieldsRemovedCode => {
    id: "transferfields-removed-code",
    assumed: "TransferFields with a Code[10] source field declared ObsoleteState = Removed and a live target field of the same number of type Code[20], Code[10], Code[5] or Text[30], source and target fields of one app, in every argument form (InitPrimaryKeyFields true or false, SkipFieldsNotMatchingType true or false): the target field keeps its value and nothing raises. Every other cell keeps the answer of transferfields-removed-field, transferfields-removed-source or main's.",
    tests: "No Microsoft test that observes it: Base Application's CustCont-Update copies a Customer into a Contact with TransferFields, which reaches this cell when an extension declares a removed Code[10] field on Customer and a live field of that number on Contact. Probe on a local DE container of the newest supported major, 2026-12-03: two tables of one app, Code[10] removed into Code[20], Code[10], Code[5] and Text[30], five argument forms each; and table extension fields of one app on Customer (removed Code[10]) and Contact (live Code[20]), five argument forms and a source read from the database. Every cell kept the target's value and copied the live fields.",
    probe: "Measured on a local container only; the corpus probe is not written yet. Not measured: other source lengths, other target lengths or types, the two older supported majors, removed fields of two apps.",
    awaiting: Awaiting {
        issues: &[],
        cases: &["no-open-probe:TransferFieldsRemovedCode"],
        since: "2026-12-03",
    },
}
