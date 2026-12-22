LateLoadRecordCompany => {
    id: "late-load-record-company",
    assumed: "A field that SetLoadFields left out and that a database record loads later (a read, LoadFields, the load before a Modify, Validate or Rename) comes from the row of the company the record has at that moment, the one it was changed to with ChangeCompany. When that company has no such row, the later load raises the JIT loading error, also when the session company has one; Rename names the unloaded fields without the Blob. When ChangeCompany came after the fetch and the row of the new company has another SystemId, or the same one and another SystemCreatedAt, the read raises InconsistentRead naming that field. Marked when the record's company is not the session company, the table has its rows per company, and the session company has another row, or a row where the record's company has none.",
    tests: "None: no Microsoft test is known to load a field later on a record of another company.",
    probe: "Corpus PR 2461 (open), tests/al-language/datatypes/record/setloadfields/LateLoadOtherCompany.al: codeunit 64404, the cells L1 to L13, G1 to G4, B1, RF1 and RF2, alike on every supported major in its CI. L10, L11 and L13 expected a value in an earlier run and read the InconsistentRead error; L13 read it on one of the three majors, where the creation times differed.",
    awaiting: Awaiting {
        issues: &[11100],
        cases: &[
            r#"corpus-pr2461:"LT SLC Tests""#,
        ],
        since: "2026-12-22",
    },
}
