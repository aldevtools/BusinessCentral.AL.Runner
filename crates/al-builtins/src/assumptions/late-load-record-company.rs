LateLoadRecordCompany => {
    id: "late-load-record-company",
    assumed: "A field that SetLoadFields left out and that a database record loads later comes from the row of the company the record has at that moment, the one it was changed to with ChangeCompany. A read, LoadFields, Validate, Rename and Delete check that row first; a Modify goes by the row version instead. No such row: the JIT loading error, also when the session company has one. A read, LoadFields and Validate name the field they need; Rename and Delete name every unloaded field without the Blobs, and with only a Blob unloaded they load nothing. LoadFields raises as a statement; with its result used it is false on a row that is gone. Another row under the key: InconsistentRead, whether ChangeCompany led to it or the row was deleted and inserted again. It names the Blob field when only one of the two rows holds a value in it, else $systemId when the SystemIds differ, else SystemCreatedAt when the creation times differ. Marked when the record's company is not the session company, the table has its rows per company, and the session company has another row, or a row where the record's company has none; and in any company for the errors and the false above, but for the ones the pinned corpus has (a read of a gone row, a read of a row with another SystemId, Validate and Rename of a gone row).",
    tests: "None: no Microsoft test is known to load a field later on a record of another company.",
    probe: "Corpus PR 2461 (open), tests/al-language/datatypes/record/setloadfields, alike on every supported major in its CI: LateLoadOtherCompany.al, codeunit 64404, the cells L1 to L17, G1 to G5, B1, RF1, RF2, C1 and C2, and LateLoadOtherCompanyCalls.al, codeunit 64400: LoadFields, Modify, Validate, Rename and Delete after a ChangeCompany in both directions (another SystemId, the same one, no row), and the cells B, C, D, E, F, G, H, I, J and K. Not served: L5 (GetBySystemId in another company, al-runner pull request 11095) and D4 (Rename in another company of a record with links to move).",
    awaiting: Awaiting {
        issues: &[11100],
        cases: &[
            r#"corpus-pr2461:"LT SLC Tests""#,
            r#"corpus-pr2461:"LT SLC Calls Tests""#,
        ],
        since: "2026-12-22",
    },
}
