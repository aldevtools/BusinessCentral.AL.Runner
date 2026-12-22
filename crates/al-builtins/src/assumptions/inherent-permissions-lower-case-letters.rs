InherentPermissionsLowerCaseLetters => {
    id: "inherent-permissions-lower-case-letters",
    assumed: "In a session whose permissions a test lowered (ADR-062), a lower-case letter of an [InherentPermissions] attribute on table data gives the indirect level for that letter, on any routine of the call stack of the access, and the Permissions property of the object whose code makes the access turns it into an allowed access (a caller's property does not count). A Get, Find('=') or FindFirst of an existing row, denied to code whose Permissions property grants the read, is denied as IndirectRead (with or without an attributed routine on the stack). Flagged: every case but the ones corpus:\"LT IA Inherent Lower Case\"/IA_LowerCaseAttribute pins (the letter i on an Insert and r on a Read, and IndirectRead for Get and FindFirst under m or d alone, each only in the pinned shape of two procedures of one codeunit, with no property but Permissions = rimd or none, called from the test codeunit; al-vm permissions/permission_probed/inherent_letter.rs). A lower-case letter for another kind of object, and a read of another method denied to code whose property grants it, refuse.",
    tests: "al-runner issue 8066: the reporter measured 63 cells on the 28 series, minor 5 (the corpus probe's tests) and reports that his suite's tests of these shapes pass on real BC. CI of the probe on the 27 series, minor 5, and the 29 series is not finished.",
    probe: "Corpus PR 2452 (open), tests/al-language/permissions/testpermissions/Y19InherentAttrIndirect.al and tests/al-language/objects/codeunit/properties/permissions/PERMXAppLowered.Codeunit.al: i, m, d and r with the attribute on the writer, a caller, a caller in another codeunit and in another app, Permissions property rimd, ri, none or for another table, sets none, R, r, R M and R with indirect d, table triggers, ReadIsolation UpdLock, and the table property InherentPermissions in lower case.",
    awaiting: Awaiting {
        issues: &[8066],
        cases: &[
            r#"corpus-pr2452:"LT IA Inherent Lower Case"/InherentPermissions_LowerCaseInsert_WriterShapes"#,
            r#"corpus-pr2452:"LT IA Inherent Lower Case"/InherentPermissions_LowerCaseModify_SetsAndShapes"#,
            r#"corpus-pr2452:"LT IA Inherent Lower Case"/InherentPermissions_LowerCaseModify_ChainsTriggersAndProperties"#,
            r#"corpus-pr2452:"LT IA Inherent Lower Case"/InherentPermissions_LowerCaseModify_UpdLockAndPassedRecord"#,
            r#"corpus-pr2452:"LT IA Inherent Lower Case"/InherentPermissions_LowerCaseDelete_SetsAndShapes"#,
            r#"corpus-pr2452:"LT IA Inherent Lower Case"/InherentPermissions_LowerCaseRead_AndLetterCombinations"#,
            r#"corpus-pr2452:"LT IA Inherent Lower Case"/InherentPermissions_TableProperty_LowerCase"#,
            r#"corpus-pr2452:"PERM XApp Lowered"/IA_XAppChain_LowerCaseLetters"#,
        ],
        since: "2026-12-22",
    },
}
