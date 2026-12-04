MovedTableStubOfDependency => {
    id: "moved-table-stub-of-dependency",
    assumed: "A table of a workspace app with `ObsoleteState = Moved` and `MovedTo` naming a direct dependency (loaded as a dependency package or compiled from source in the same run) that declares a table with the same id and name and no ObsoleteState compiles (no AL0264), and a name or id that finds both resolves to the dependency's table (al-sema `Workspace::moved_table_of_dependency`). Every test of a program with such a pair is flagged. The pair raises no AR0001 duplicate id or name either (al-sema `Workspace::report_duplicates`). Other obsolete states, a missing MovedTo, a transitive dependency, another name and an obsolete dependency table keep AL0264. The stub's content is not used: its own OnInsert does not run on Insert(true), a field only the stub declares is not a field of the table (naming it is AL0132), and a stub field of another type leaves the live field's type. An app that names the stub's app as a dependency and that BC does not let see the live table's app (it neither is nor names that app, and no app it sees through a dependency with `propagateDependencies: true` names it) gets AL0797 for a Record variable, parameter or named return value by plain name (also through `using`) or by id, temporary or not, and for `Database::` by name, plain or namespace-qualified (al-sema `Workspace::moved_stub_named_alone`). Its text is `Table '<name>' is moved. ` followed by `Reason: <ObsoleteReason>.` and `Tag: <ObsoleteTag>.`, each only when the stub sets it, joined by a space. When an app on the way is a dependency package, whose `propagateDependencies` the runner does not read, the reference keeps main's result (no AL0797). A Record by namespace-qualified name, `Database::` by id and RecordRef.Open by id from such an app compile and resolve to the live table (run time not measured; a namespace-qualified Record binds the stub on BC, so a member only the stub declares is AL0132 in the runner).",
    tests: "No Microsoft test. An outside report: alc 18.1 compiles the pair (al-runner issue 7914); Microsoft's Base Application of a recent release declares tables 231, 308, 309, 310 and 1263 so against Business Foundation. The probe merged at corpus commit 00450b0a (not yet pinned): both fixture apps compiled from source, the stub app depending on the live app (tests/al-language-xapp-b/app.json, MvXbMovedStub.al:6-12, MvXaLiveTable.al:6), compile and publish on every major the corpus CI runs. Corpus PR 1939 (open), measured on a local BC of each major the corpus CI runs: a stub with its own OnInsert, with a field the live table lacks and with a field of another type, each for an app on both apps (MvMovedStubShapes.al:20, :42, :65; must-not-compile 4123 AL0132), an app on the stub's app only (must-not-compile 4120 to 4132 and 4136 to 4139: AL0797 for each Record site, by id, through `using`, `Database::` plain, through `using` and namespace-qualified, the text without ObsoleteReason or ObsoleteTag; 4133 to 4135: a namespace-qualified Record and RecordRef.Open by id compile), and an app that sees fixture A through fixture U, which propagates its dependencies (4140 to 4143: no AL0797). The compile cells read the same on every major the corpus CI runs.",
    probe: "XApp A gets a table and XApp B its Moved stub (MovedTo XApp A); a main app test inserts a row by name and reads it with Get and RecordRef.Open by id (corpus PR 1363, tests/al-language/table-objects/moved-tables/MvMovedTableTests.al). Stubs changed in one fact against the pair and an app on the stub's app only (corpus PR 1939, tests/al-language/table-objects/moved-tables/MvMovedStubShapes.al, must-not-compile 4120 to 4143, fixture XApp U with propagateDependencies).",
    awaiting: Awaiting {
        issues: &[7914],
        cases: &[
            r#"corpus-pr1363:"MV Moved Table Tests""#,
            r#"corpus-pr1939:"MV Moved Stub Shapes""#,
            "must-not-compile:4120-moved-table-record-stub-app-only",
            "must-not-compile:4121-moved-table-database-const-stub-app-only",
            "must-not-compile:4122-moved-table-own-trigger-stub-app-only",
            "must-not-compile:4123-moved-stub-extra-field-not-in-table",
            "must-not-compile:4124-moved-stub-global-record-var",
            "must-not-compile:4130-moved-stub-database-namespace",
            "must-not-compile:4136-moved-stub-no-obsolete-reason",
            "must-not-compile:4138-moved-stub-no-reason-no-tag",
            "must-not-compile:4140-moved-stub-propagated-record-binds-live",
            "must-not-compile:4143-moved-stub-second-dep-propagates-database",
        ],
        since: "2026-11-12",
    },
}
