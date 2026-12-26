TableExtensionTryResultAssigned => {
    id: "table-extension-try-result-assigned",
    assumed: "The result of a bare call of a [TryFunction] that a table extension declares (local, internal or public, of the calling extension or of another extension of the same table), assigned to a Boolean in the code of a table extension, is true when the function ends and false when it raises an error, as in a codeunit. A write inside such a function stops with TryFunctionWrite. A target of another type does not compile (AL0122, from Boolean). A call through a record (Rec.TryX()) and a call in a condition ran before this entry and are not part of it.",
    tests: "None: no Microsoft test is known that assigns such a result in a table extension.",
    probe: "Corpus PR 99999, tests/al-language/errors/tryfunction/TryFunctionInExtension.al, codeunit \"ERR TryExt Tests\", and must-not-compile 6223.",
    awaiting: Awaiting {
        issues: &[11244],
        cases: &[r#"corpus-pr99999:"ERR TryExt Tests""#, "corpus-pr99999:must-not-compile:6223-tryfunction-result-assigned-to-other-type"],
        since: "2026-12-26",
    },
}
