MissingObjectCallerNested => {
    id: "missing-object-caller-nested",
    assumed: "The caller the missing-object error names for a run by id at no try depth above a [Test] method, in the form with the number only (Query.SaveAsXml: the number and the OutStream, its answer dropped), in these layouts by the frames above the test method (al-vm missing_object.rs `measured_run_caller`). A plain frame is a procedure of a codeunit other than the test codeunit that a procedure called by name (no trigger, no event frame, no subscriber, no interface call). None, the test method runs it, with no test runner codeunit of the workspace below it: \"Test Runner - Mgt\" for Query.SaveAsXml. One plain frame: the test codeunit for Page.Run and Query.SaveAsXml. Two plain frames of two codeunits: the first of them for Report.Run, Page.Run, Xmlport.Run and Query.SaveAsXml. Two plain frames of one codeunit: that codeunit for Codeunit.Run as a statement. Three plain frames of three codeunits: the second of them for Codeunit.Run as a statement and Report.Run. A plain frame of codeunit P, the frame of an [IntegrationEvent(false, false)] of P (exactly these two arguments) and its EventSubscriber in a codeunit other than P and the test codeunit: P for Codeunit.Run as a statement. Another argument count in a listed layout is outside this entry: a read of its text refuses. Pinned, not assumed: the runner for Xmlport.Run from the test method with no test runner codeunit of the workspace below it (errors/error-texts/AzErrorTexts.al:574), two plain frames of two codeunits for Codeunit.Run (errors/error-texts/AzErrorTexts.al:596) and of one codeunit for Xmlport.Export with the number and the OutStream (xmlports/import/XpTStaticAndInstance.al:48). Every other layout, Codeunit.Run with its result used in the layouts above that name it as a statement, an IntegrationEvent with other arguments and a direct run under a workspace test runner codeunit keep the answer of the outermost object; a query there refuses.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 1716 (aldevtools/BusinessCentral.AL.Language.Tests, open), tests/al-language/errors/MissingObjectCaller.al: Direct_Query (\"Test Runner - Mgt\"), Helper_All (test, MOC Inner: the test codeunit for a page and a query), Nested_All (test, MOC Outer, MOC Inner: \"MOC Outer\" for a codeunit, report, page, xmlport and query), Deep_All (test, MOC Top, MOC Outer, MOC Inner: \"MOC Outer\" for a codeunit and a report), HelperLocal_Codeunit (test, MOC Inner, a local procedure of MOC Inner: \"MOC Inner\"), Subscriber_Codeunit (test, MOC Publisher.Raise, its IntegrationEvent(false, false), the subscriber in MOC Subscriber: \"MOC Publisher\"); Codeunit.Run is a statement in Deep_All, HelperLocal_Codeunit and Subscriber_Codeunit. Measured on local Business Central of the majors 27, 28 and 29 (minors 5, 5 and 0) under runner 130450, the same names on all three; the nested cells also on the TestRunnerHub, with the same names.",
    awaiting: Awaiting {
        issues: &[9715],
        files: &[
            "tests/al-language/errors/MissingObjectCaller.al::Direct_Query",
            "tests/al-language/errors/MissingObjectCaller.al::Helper_All",
            "tests/al-language/errors/MissingObjectCaller.al::Nested_All",
            "tests/al-language/errors/MissingObjectCaller.al::Deep_All",
            "tests/al-language/errors/MissingObjectCaller.al::HelperLocal_Codeunit",
            "tests/al-language/errors/MissingObjectCaller.al::Subscriber_Codeunit",
        ],
        since: "2026-11-29",
    },
}
