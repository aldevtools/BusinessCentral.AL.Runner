TransferFieldsRemovedTextCode => {
    id: "transferfields-removed-text-code",
    assumed: "TransferFields with a Code or Text source field of any length declared ObsoleteState = Removed and a live Code or Text target field of any length with the same number (also one declared ObsoleteState = Pending), source and target fields of one app, in every argument form (InitPrimaryKeyFields true or false, SkipFieldsNotMatchingType true or false) and from a temporary source record: the target field keeps its value and nothing raises. This includes table extension fields of one app on two tables of another app. Every other cell keeps the answer of transferfields-removed-field, transferfields-removed-source or main's.",
    tests: "No Microsoft test that observes it: Base Application's CustCont-Update copies a Customer into a Contact with TransferFields, which reaches this cell when an extension declares a removed field on Customer and a live field of that number on Contact. Corpus probe record/TransferFieldsRemovedText.al (pull request not opened yet), 29 of 29 on a local DE container of the newest supported major, 2026-12-03: removed Code[10], Code[20], Code[100], Text[30], Text[140] and Text[2048] source fields into Code[5], Code[250], Text[5] and Text[2048] targets (two of them Pending), five argument forms and a temporary source each; and a removed Code[20] table extension field on Sales Invoice Header into the live one on Sales Header, five argument forms. The repros of al-runner issues 10187 and 10001 are of these shapes.",
    probe: "Written: record/TransferFieldsRemovedText.al (corpus pull request not opened yet; its CI measures the three supported majors). Not measured: target types other than Code and Text, removed fields of two apps, RecordRef and FieldRef based copies.",
    awaiting: Awaiting {
        issues: &[10001, 10187, 10194],
        cases: &["no-open-probe:TransferFieldsRemovedText"],
        since: "2026-12-03",
    },
}
