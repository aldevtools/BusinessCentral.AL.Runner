MovedTableStubOfDependency => {
    id: "moved-table-stub-of-dependency",
    assumed: "A table of a workspace app with `ObsoleteState = Moved` and `MovedTo` naming a direct dependency (loaded as a dependency package or compiled from source in the same run) that declares a table with the same id and name and no ObsoleteState compiles (no AL0264), and a name or id that finds both resolves to the dependency's table (al-sema `Workspace::moved_table_of_dependency`). Every test of a program with such a pair is flagged. The pair raises no AR0001 duplicate id or name either (al-sema `Workspace::report_duplicates`). Other obsolete states, a missing MovedTo, a transitive dependency, another name and an obsolete dependency table keep AL0264. The stub's own triggers and procedures are not measured; the dependency's table is used.",
    tests: "No Microsoft test. An outside report: alc 18.1 compiles the pair (al-runner issue 7914); Microsoft's Base Application 28.4 declares tables 231, 308, 309, 310 and 1263 so against Business Foundation. The probe merged at corpus commit 00450b0a (not yet pinned): both fixture apps compiled from source, the stub app depending on the live app (tests/al-language-xapp-b/app.json, MvXbMovedStub.al:6-12, MvXaLiveTable.al:6), compile and publish on every major the corpus CI runs.",
    probe: "XApp A gets a table and XApp B its Moved stub (MovedTo XApp A); a main app test inserts a row by name and reads it with Get and RecordRef.Open by id (corpus PR 1363, tests/al-language/table-objects/moved-tables/MvMovedTableTests.al).",
    awaiting: Awaiting {
        issues: &[7914],
        cases: &[r#"corpus-pr1363:"MV Moved Table Tests""#],
        since: "2026-11-12",
    },
}
