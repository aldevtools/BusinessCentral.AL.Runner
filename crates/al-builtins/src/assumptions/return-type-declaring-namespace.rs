ReturnTypeDeclaringNamespace => {
    id: "return-type-declaring-namespace",
    assumed: "A procedure of another object declared `Make() R: Record <name>` names the table its own file finds by the name (its namespace, its usings, the global namespace). A caller in another namespace whose own reading of the name finds another table (a table of that name in the caller's namespace or a namespace it uses) reads the fields and calls the procedures of the declaring file's table on the result (al-sema `Checker::qualify_ret`). A caller that finds no table by the name and other return types (enums, codeunits and other objects) keep main's reading of the name. The mark is raised where such a call is lowered.",
    tests: "No Microsoft test. A test app whose namespace declares a table named like the one a dependency app's procedure returns.",
    probe: "Corpus PR 1791: tests/al-language/language/namespaces/NsReturnTypeTests.al (codeunit 77101 \"LT NS Return Type Tests\", a field and a procedure of the returned record of the twin in the other namespace), measured on a local BC 29.1.",
    awaiting: Awaiting {
        issues: &[9892],
        cases: &[r#"corpus-pr1791:"LT NS Return Type Tests""#],
        since: "2026-12-01",
    },
}
