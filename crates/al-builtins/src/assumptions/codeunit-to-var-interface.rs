CodeunitToVarInterface => {
    id: "codeunit-to-var-interface",
    assumed: "A local codeunit variable whose codeunit implements the interface, passed as the one argument of a bare call to the one `var` parameter of that interface type, does not compile: AL0133 `Argument 1: cannot convert from 'Codeunit \"<codeunit>\"' to 'var Interface \"<interface>\"'` at the argument (al-sema `check/conv.rs`, `al_codeunit_to_var_interface`). Judged only when the call sits in a procedure of a codeunit, with no `with` statement around it, and calls a procedure of that same codeunit without overloads. The same variable passed by value compiles. A codeunit that does not implement the interface, a codeunit parameter or global, an overloaded procedure, a second parameter, a `with` around the call, a trigger, and a procedure of a table, page or other object are not judged and compile as before. A compile refusal ends before any test runs, so it carries no flagged-pass mark.",
    tests: "No Microsoft test. Corpus pull request 1564 (merged, not pinned yet): must-not-compile 3833-codeunit-to-var-interface-parameter.al expects this AL0133 for a local codeunit variable passed in a bare call to the one `var Interface` parameter of a procedure of the same codeunit (D3833); the passed codeunit (C3833) is another one.",
    probe: "Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/1564 (merged at 8d22b51f, not pinned yet): must-not-compile 3833.",
    awaiting: Awaiting {
        issues: &[8980],
        files: &["tests/must-not-compile/cases/3833-codeunit-to-var-interface-parameter.al"],
        since: "2026-11-29",
    },
}
