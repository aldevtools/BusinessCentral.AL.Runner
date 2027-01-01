StoredRecordFlowfieldReadUnchecked => {
    id: "stored-record-flowfield-read-unchecked",
    assumed: "Without read permission on the CalcFormula table, Count and FindFirst of a stored record of the session's company apply a filter on a FlowField of an app table over app tables of TableType Normal, when codeunit or table code makes the read, with the FlowFields in the conditions of the source rows; and Record.CalcFields of one FlowField over User on a stored Access Control record, called by codeunit code only, is calculated, with no read asked on Access Control; and User.Get of the session user's own row by codeunit code raises the User Read denial, as the Base Application subscriber of a temporary Access Control insert does (al-vm permission_temporary_flowfield.rs). Flagged: a read the sets would deny. FindSet, FindLast, Find, IsEmpty, CountApprox, Next, RecordRef, page code, FieldRef.CalcField of Access Control and a read the license caps keep the answer they had without this assumption, though BC accepted several of them in the probe.",
    tests: "al-runner issues 12173 and 12174: the reporter's repro.",
    probe: "Corpus PR 2940, tests/al-language/permissions/stored-flowfield/SffTests.al, and corpus PR 2856 (TffRouteTests.al), BC 27.5, 28.5 and 29.0.",
    awaiting: Awaiting {
        issues: &[12173, 12174],
        cases: &[
            r#"corpus-pr2940:"LT SFF Tests"/RecordMethodsAcceptAFlowFieldFilter"#,
            r#"corpus-pr2940:"LT SFF Tests"/ExistFilterAndNoMatchCountWithoutRead"#,
            r#"corpus-pr2940:"LT SFF Tests"/StoredAccessControlReadsUserNameWithoutReadOnUser"#,
            r#"corpus-pr2940:"LT SFF Tests"/TemporaryAccessControlInsertOfTheSessionUserIsRefused"#,
            r#"corpus-pr2856:"LT TFF Route Tests"/TableAndPageCode"#,
            r#"corpus-pr2856:"LT TFF Route Tests"/SystemTableHolder"#,
        ],
        since: "2027-01-01",
    },
}
