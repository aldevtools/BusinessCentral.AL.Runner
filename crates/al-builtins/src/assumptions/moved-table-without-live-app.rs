MovedTableWithoutLiveApp => {
    id: "moved-table-without-live-app",
    assumed: "A name that finds a table with `ObsoleteState = Moved`, a `MovedTo`, an `ObsoleteReason` and an `ObsoleteTag`, where no loaded app has the id `MovedTo` names and no app the naming object's app sees declares it as a dependency, does not compile: AL0797 at the member (the variable, parameter, field, property or `Database::` that holds the name), with the text `Table '<name>' is moved. Reason: <ObsoleteReason>. Tag: <ObsoleteTag>.` (al-sema `Workspace::moved_table_named`, `Workspace::moved_without_live_app`). The table is one of the naming object's own app or of an app it sees (a dependency). Sites: a field's TableRelation in a table and in a table extension, one branch of a conditional relation, a relation onto a field of the moved table (corpus PR 2377, must-not-compile 5523 to 5526, `alcodes/moved_table_references.rs`); and, measured with a local AL compiler only, a TableRelation of a table extension `modify` and of a page field, a CalcFormula, a page's SourceTable, a Record variable, parameter or return value by plain name (`alcodes/moved_stub_variables.rs`) and `Database::` by name (`check/infer.rs`). The naming object has no ObsoleteState of its own: the compiler accepts the name in an object that is Moved. Not covered, so main's result (compiles): another obsolete state, a missing `MovedTo`, `ObsoleteReason` or `ObsoleteTag`, a `MovedTo` that names a loaded app (the stub of a dependency's table keeps `moved-table-stub-of-dependency`), a namespace-qualified name, a Permissions entry, a report or query data item.",
    tests: "No Microsoft test. An outside report: al-runner issue 10956 (the repro file compiles in the runner, the AL compiler gives AL0797). Corpus PR 2377 (open), compiled with the AL compiler on each major the corpus CI runs: must-not-compile 5523 to 5526, AL0797 for each. The other sites: the AL compiler (the dotnet tool) on the symbols of two majors, AL0797 for each; a moved table of a dependency package on the newer of the two; no error for a relation inside a table that is itself Moved.",
    probe: "Corpus PR 2377, https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2377: must-not-compile 5523 to 5526. No probe pull request yet for the other sites: handoff fix-10956-moved-table-relation lists the cases to write (CalcFormula, page field relation, modify relation, SourceTable, Record variable, Database::, Permissions, a dependency's moved table, a relation inside a Moved object).",
    awaiting: Awaiting {
        issues: &[10956],
        cases: &[
            "must-not-compile:5523-tablerelation-onto-moved-table",
            "must-not-compile:5524-tableext-tablerelation-onto-moved-table",
            "must-not-compile:5525-conditional-tablerelation-one-branch-moved",
            "must-not-compile:5526-tablerelation-onto-field-of-moved-table",
            "no-open-probe:moved-table-calcformula",
            "no-open-probe:moved-table-page-field-relation",
            "no-open-probe:moved-table-modify-relation",
            "no-open-probe:moved-table-page-source-table",
            "no-open-probe:moved-table-record-variable",
            "no-open-probe:moved-table-database-const",
            "no-open-probe:moved-table-of-dependency-relation",
            "no-open-probe:moved-table-relation-in-moved-object",
        ],
        since: "2026-12-18",
    },
}
