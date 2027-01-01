StoredRecordFlowfieldReadUnchecked => {
    id: "stored-record-flowfield-read-unchecked",
    assumed: "Without read permission on the CalcFormula table, Count and FindFirst of a stored record of the session's company apply a filter on an Integer sum or an exist FlowField, not negated, of an app table over an app table of TableType Normal, when codeunit or table code makes the read; and Record.CalcFields of the FlowField User Name on a stored Access Control record, called by codeunit code only, is calculated, with no read asked on Access Control (al-vm permission_temporary_flowfield.rs). Flagged: a read the sets would deny. FindSet, FindLast, Find, IsEmpty, CountApprox, Next, RecordRef, page code, FieldRef.CalcField of Access Control, other CalcFormula methods and value types, a negated formula, a FlowField in a condition of the source rows and a read the license caps keep the answer they had without this assumption, though BC accepted several of them in the probe.",
    tests: "al-runner issues 12173 and 12174: the reporter's repro.",
    probe: "Corpus PR 2940, tests/al-language/permissions/stored-flowfield/SffTests.al, and corpus PR 2856 (TffRouteTests.al).",
    awaiting: Awaiting {
        issues: &[12173, 12174],
        cases: &[
            r#"corpus-pr2940:"LT SFF Tests"/RecordMethodsAcceptAFlowFieldFilter"#,
            r#"corpus-pr2940:"LT SFF Tests"/ExistFilterAndNoMatchCountWithoutRead"#,
            r#"corpus-pr2940:"LT SFF Tests"/StoredAccessControlReadsUserNameWithoutReadOnUser"#,
            r#"corpus-pr2856:"LT TFF Route Tests"/TableAndPageCode"#,
            r#"corpus-pr2856:"LT TFF Route Tests"/SystemTableHolder"#,
        ],
        since: "2027-01-01",
    },
}
