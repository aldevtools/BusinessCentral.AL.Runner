TableExtensionTryResultAssigned => {
    id: "table-extension-try-result-assigned",
    assumed: "The result of a bare call of a [TryFunction] that a table extension declares (any one of the calling extension; a protected, internal or public one of another extension of the same table in the same app), assigned to a Boolean in the code of a table extension, is true when the function ends and false when it raises an error, as in a codeunit. A target of another type does not compile (AL0122, from Boolean, for a function the object itself declares). A call through a record (Rec.TryX()) and a call in a condition ran before this entry and are not part of it, nor is an assignment in a dependency app or beside an overload that declares a result. Not served, AL0122 from None as before: a local function of another extension, a function of an extension in another app, the code of the table itself, and in a with statement a local function or the record of another table. Not served: a write to a table that has table-extension triggers or subscribers for that write, inside the function (test TableExt_LocalTryModifiesXRec_AssignedInModifyTrigger_Throws), stays refused.",
    tests: "None: no Microsoft test is known that assigns such a result in a table extension.",
    probe: "Corpus PR 2910, tests/al-language/errors/tryfunction/TryFunctionInExtension.al, codeunit \"ERR TryExt Tests\" (the forms and the callers), and must-not-compile 6223 (compiled by hand: the three supported majors give the AL0122 errors, the 27 series without the second sentence of the message). Corpus PR 3160, same file and codeunit: the protected functions of the calling and of another extension and the internal one of another extension (TableExt_ProtectedTry_Assigned_TrueAndFalse, TableExt_ProtectedTryOfOtherExtension_Assigned_TrueAndFalse, TableExt_InternalTryOfOtherExtension_Assigned_TrueAndFalse), and the same in a with statement whose record holds another value than Rec (TableExt_ProtectedTry_AssignedInWith_UsesTheWithRecord, TableExt_RestrictedTryOfOtherExtension_AssignedInWith_UsesTheWithRecord). Measured with a standalone app on a local BC before the corpus run.",
    awaiting: Awaiting {
        issues: &[11244],
        cases: &[
            r#"corpus-pr2910:"ERR TryExt Tests""#,
            r#"corpus-pr3160:"ERR TryExt Tests"/TableExt_ProtectedTry_Assigned_TrueAndFalse"#,
            r#"corpus-pr3160:"ERR TryExt Tests"/TableExt_ProtectedTryOfOtherExtension_Assigned_TrueAndFalse"#,
            r#"corpus-pr3160:"ERR TryExt Tests"/TableExt_InternalTryOfOtherExtension_Assigned_TrueAndFalse"#,
            r#"corpus-pr3160:"ERR TryExt Tests"/TableExt_ProtectedTry_AssignedInWith_UsesTheWithRecord"#,
            r#"corpus-pr3160:"ERR TryExt Tests"/TableExt_RestrictedTryOfOtherExtension_AssignedInWith_UsesTheWithRecord"#,
            "must-not-compile:6223-tryfunction-result-assigned-to-other-type",
        ],
        since: "2026-12-26",
    },
}
