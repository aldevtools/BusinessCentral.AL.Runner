TableExtensionTryResultAssigned => {
    id: "table-extension-try-result-assigned",
    assumed: "The result of a bare call of a [TryFunction] that a table extension declares (any of the calling extension; of another extension of the same table a public one, or an internal one of the same app), assigned to a Boolean in the code of a table extension, is true when the function ends and false when it raises an error, as in a codeunit. A target of another type does not compile (AL0122, from Boolean, for a function the object itself declares). A call through a record (Rec.TryX()) and a call in a condition ran before this entry and are not part of it, nor is an assignment in a dependency app or beside an overload that declares a result. Not served, AL0122 from None as before: a local or protected function of another extension, an internal one of another app, the code of the table itself, and in a with statement a local function or the record of another table. Not served: a write to a table that has table-extension triggers or subscribers for that write, inside the function (test TableExt_LocalTryModifiesXRec_AssignedInModifyTrigger_Throws), stays refused.",
    tests: "None: no Microsoft test is known that assigns such a result in a table extension.",
    probe: "Corpus PR 2910, tests/al-language/errors/tryfunction/TryFunctionInExtension.al, codeunit \"ERR TryExt Tests\" (the forms and the callers), and must-not-compile 6223.",
    awaiting: Awaiting {
        issues: &[11244],
        cases: &[r#"corpus-pr2910:"ERR TryExt Tests""#, "must-not-compile:6223-tryfunction-result-assigned-to-other-type"],
        since: "2026-12-26",
    },
}
