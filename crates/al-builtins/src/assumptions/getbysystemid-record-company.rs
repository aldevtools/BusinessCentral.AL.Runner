GetBySystemIdRecordCompany => {
    id: "getbysystemid-record-company",
    assumed: "GetBySystemId of a database record looks the SystemId up in the company the record was changed to with ChangeCompany, and for a RecordRef in the company it was opened in or changed to, as Get does: a row that only the session company has is not found, and with the same SystemId in both companies the row of the record's company is loaded. A miss with the result unused raises the error of a miss in the session company. Marked when the record's company is not the session company, the table has its rows per company, and the lookup in the session company gives another answer (another row, or a hit for a miss) (al-vm recmeta.rs `first_row_where`).",
    tests: "None: no Microsoft test is known to call GetBySystemId on a record of another company.",
    probe: "Corpus PR 2351 (merged at 5d101711, not yet pinned), tests/al-language/record/system-fields/GetBySystemIdOtherCompany.al: codeunit 64396, the tests named below, alike on every supported major in its CI. Corpus PR 2454 (open; run 51053300487, all 15 tests pass, alike on every supported major), GetBySystemIdOtherCompanyEffects.al in the same folder: codeunit 64397. What follows the lookup is in the record's company too: SetAutoCalcFields, CalcFields, Modify, Delete, Rename, a filter that excludes the row, SetLoadFields of the field that is read, committed rows, a row of the session company read first, and a RecordRef from GetTable. Not measured: a field that SetLoadFields left out and that is read after the lookup.",
    awaiting: Awaiting {
        issues: &[10911],
        cases: &[
            r#"corpus-pr2351:"SID Co GetBySystemId Tests""#,
            r#"corpus-pr2454:"SID FX Tests""#,
        ],
        since: "2026-12-22",
    },
}
