MissingObjectCallerNested => {
    id: "missing-object-caller-nested",
    assumed: "The missing-object error of a run by id at no try depth names the object of the frame below the calling frame, when every frame from the one above the test method's up to the calling frame is a procedure of a codeunit other than the test codeunit that a procedure called by name (no trigger, no event subscriber, no interface call; al-vm missing_object.rs `nested_codeunit_caller`). Only these layouts, by the procedures above the test method: two of two codeunits for Report.Run, Page.Run and Xmlport.Run; two of one codeunit for Codeunit.Run; three of three codeunits for Codeunit.Run and Report.Run. The arguments after the number do not change the frames and are not told apart. Pinned, not assumed: two of two codeunits for Codeunit.Run (errors/error-texts/AzErrorTexts.al:596) and two of one codeunit for Xmlport.Export (xmlports/import/XpTStaticAndInstance.al:48). Every other layout and run keeps the answer of the outermost object.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 1716 (aldevtools/BusinessCentral.AL.Language.Tests, open), tests/al-language/errors/MissingObjectCaller.al: Nested_All (test, MOC Outer, MOC Inner: \"MOC Outer\" for a codeunit, report, page and xmlport), Deep_All (test, MOC Top, MOC Outer, MOC Inner: \"MOC Outer\" for a codeunit and a report), HelperLocal_Codeunit (test, MOC Inner, a local procedure of MOC Inner: \"MOC Inner\"). Measured on local Business Central of the majors 27, 28 and 29 (minors 5, 5 and 0) under runner 130450, the same names on all three; the nested cells also on the TestRunnerHub, with the same names.",
    awaiting: Awaiting {
        issues: &[9715],
        files: &["tests/al-language/errors/MissingObjectCaller.al::Nested_All"],
        since: "2026-11-29",
    },
}
