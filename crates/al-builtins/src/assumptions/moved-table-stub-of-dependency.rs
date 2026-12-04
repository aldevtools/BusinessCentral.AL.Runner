MovedTableStubOfDependency => {
    id: "moved-table-stub-of-dependency",
    assumed: "A table of a workspace app with `ObsoleteState = Moved` and `MovedTo` naming a direct dependency (loaded as a dependency package or compiled from source in the same run) that declares a table with the same id and name and no ObsoleteState compiles (no AL0264), and a name or id that finds both resolves to the dependency's table (al-sema `Workspace::moved_table_of_dependency`). Every test of a program with such a pair is flagged. The pair raises no AR0001 duplicate id or name either (al-sema `Workspace::report_duplicates`). Other obsolete states, a missing MovedTo, a transitive dependency, another name and an obsolete dependency table keep AL0264. The stub's content is not used: its own OnInsert does not run on Insert(true), a field only the stub declares is not a field of the table (naming it is AL0132), and a stub field of another type leaves the live field's type. An app that names the stub's app as a dependency and not the live table's app gets AL0797 `Table '<name>' is moved. Reason: <ObsoleteReason>. Tag: <ObsoleteTag>.` for a local Record variable of a procedure and for `Database::` by name (al-sema `Workspace::moved_stub_named_alone`); its other references to the table (a global variable, a parameter, a trigger's variable, a temporary variable, an id, RecordRef.Open by id) keep compiling and resolve to the live table (not measured; main does the same for a pair whose live app is a package).",
    tests: "No Microsoft test. An outside report: alc 18.1 compiles the pair (al-runner issue 7914); Microsoft's Base Application of a recent release declares tables 231, 308, 309, 310 and 1263 so against Business Foundation. The probe merged at corpus commit 00450b0a (not yet pinned): both fixture apps compiled from source, the stub app depending on the live app (tests/al-language-xapp-b/app.json, MvXbMovedStub.al:6-12, MvXaLiveTable.al:6), compile and publish on every major the corpus CI runs. Corpus PR 1939 (open), measured on a local BC of each major the corpus CI runs: a stub with its own OnInsert, with a field the live table lacks and with a field of another type, each for an app on both apps (MvMovedStubShapes.al:20, :42, :65; must-not-compile 4123 AL0132), and an app on the stub's app only (must-not-compile 4120 and 4122 a Record variable, 4121 `Database::`: AL0797).",
    probe: "XApp A gets a table and XApp B its Moved stub (MovedTo XApp A); a main app test inserts a row by name and reads it with Get and RecordRef.Open by id (corpus PR 1363, tests/al-language/table-objects/moved-tables/MvMovedTableTests.al). Stubs changed in one fact against the pair and an app on the stub's app only (corpus PR 1939, tests/al-language/table-objects/moved-tables/MvMovedStubShapes.al, must-not-compile 4120 to 4123).",
    awaiting: Awaiting {
        issues: &[7914],
        cases: &[
            r#"corpus-pr1363:"MV Moved Table Tests""#,
            r#"corpus-pr1939:"MV Moved Stub Shapes""#,
            "must-not-compile:4120-moved-table-record-stub-app-only",
            "must-not-compile:4121-moved-table-database-const-stub-app-only",
            "must-not-compile:4122-moved-table-own-trigger-stub-app-only",
            "must-not-compile:4123-moved-stub-extra-field-not-in-table",
        ],
        since: "2026-11-12",
    },
}
