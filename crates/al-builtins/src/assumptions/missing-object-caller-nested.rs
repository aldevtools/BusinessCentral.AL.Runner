MissingObjectCallerNested => {
    id: "missing-object-caller-nested",
    assumed: "The missing-object error of a codeunit, report, page or xmlport run at no try depth names the object of the frame below the calling frame, when the calling frame and every frame down to the test codeunit's are procedures of codeunits that a procedure called by name (no trigger, no event subscriber, no interface call) and the frame below the calling frame is not the test codeunit's (al-vm missing_object.rs `nested_codeunit_caller`). Pinned for a codeunit run by the second of two procedures of two codeunits (errors/error-texts/AzErrorTexts.al:596); this entry covers the report, page and xmlport in that shape, a call three procedures deep, and a local procedure of the same codeunit as the calling frame's caller.",
    tests: "No Microsoft test.",
    probe: "Corpus PR PROBE_PR (aldevtools/BusinessCentral.AL.Language.Tests, open), tests/al-language/errors/MissingObjectCaller.al: Nested_All (test, MOC Outer, MOC Inner: \"MOC Outer\" for a codeunit, report, page and xmlport), Deep_All (test, MOC Top, MOC Outer, MOC Inner: \"MOC Outer\"), HelperLocal_Codeunit (test, MOC Inner, a local procedure of MOC Inner: \"MOC Inner\"). Measured on local Business Central 27.5, 28.5 and 29.0 under runner 130450 and on the TestRunnerHub, the same names on all six.",
    awaiting: Awaiting {
        issues: &[9715],
        files: &["tests/al-language/errors/MissingObjectCaller.al::Nested_All"],
        since: "2026-11-29",
    },
}
