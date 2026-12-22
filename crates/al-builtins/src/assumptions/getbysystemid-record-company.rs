GetBySystemIdRecordCompany => {
    id: "getbysystemid-record-company",
    assumed: "GetBySystemId of a database record looks the SystemId up in the company the record was changed to with ChangeCompany, and for a RecordRef in the company it was opened in or changed to, as Get does: a row that only the session company has is not found, and with the same SystemId in both companies the row of the record's company is loaded. A miss with the result unused raises the error of a miss in the session company. Marked when the record's company is not the session company and the table has its rows per company (al-vm recmeta.rs `first_row_where`).",
    tests: "None: no Microsoft test is known to call GetBySystemId on a record of another company.",
    probe: "Corpus PR 2351 (merged at 5d101711, not yet pinned), tests/al-language/record/system-fields/GetBySystemIdOtherCompany.al: codeunit 64396, the tests named below, alike on every supported major in its CI. Still to measure: what follows the lookup (SetAutoCalcFields, a Modify, a Delete, a Rename), a filter and SetLoadFields on the record; the runtime does there what it does after a Get in the record's company.",
    awaiting: Awaiting {
        issues: &[10911],
        cases: &[r#"corpus-pr2351:"SID Co GetBySystemId Tests""#],
        since: "2026-12-22",
    },
}
