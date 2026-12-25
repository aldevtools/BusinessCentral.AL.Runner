TemporaryRecordFlowfieldReadUnchecked => {
    id: "temporary-record-flowfield-read-unchecked",
    assumed: "A FlowField of a temporary record is calculated without read permission on its CalcFormula table, under any assigned permission sets: Record.CalcFields (from a codeunit, a table procedure or a page trigger), FieldRef.CalcField, and a filter on the FlowField read by Count or FindFirst, with the FlowFields in the conditions of its source rows (al-vm permission_temporary_flowfield.rs). Flagged: a calculation the sets would deny. A page control bound to such a FlowField keeps the refusal, and so does every other caller.",
    tests: "al-runner issue 11796: the reporter's repro passes on BC 27.5, 28.5 and 29.0.",
    probe: "Corpus PR 2785, tests/al-language/permissions/temp-flowfield/TffTests.al: all calculation methods, routes, sets and row states of a temporary holder, with stored controls.",
    awaiting: Awaiting {
        issues: &[11796],
        cases: &[r#"corpus-pr2785:"LT TFF Tests""#],
        since: "2026-12-25",
    },
}
