HeldHostClosedAtTestEnd => {
    id: "held-host-closed-at-test-end",
    assumed: "A Card page the test opened with OpenView or OpenEdit and left open at the end of the test method, held by a Page variable of a SingleInstance codeunit (a subscriber kept the sender of the page's own IncludeSender event), declaring OnClosePage with or without OnQueryClosePage (answering true or false), closes at the end of the test as it closes at TestPage.Close(), and afterwards the code of that page reaches its shown CardPart through CurrPage.<part>.Page as it does after TestPage.Close(): the part's procedures, globals and Rec fields answer (corpus PR 1983 F06 and F10: the next test's factbox event reaches the held host, RefreshPageData returns 2). Served for the shown CardPart of a top-level Card only. Refused, as before and not part of the assumption: a hidden part, a part of another type, a page of another type, OpenNew, a modal run, a page whose OnQueryClosePage raised an error (a veto by the answer false is served: the TestPage is closed all the same, as after a vetoed TestPage.Close(); a veto by a Confirm answer is not measured), and what a page method or a Rec method other than Count of the part does (the refusals of held-page-part-after-testpage-close).",
    tests: "No Microsoft test run on BC for this shape here. al-runner issue 6924: 9 tests of an outside reporter's suite (codeunits 81738, 81007, 81008) pass on real BC; the previous test leaves the held document page open and the next test's factbox event calls it.",
    probe: "Corpus PR 1983 (merged on corpus master, not yet in the pin), tests/al-language/objects/codeunit/properties/singleinstance/PGAHAHolder.Codeunit.al F02, F04, F06, F08, F10 and F12 (host with and without OnQueryClosePage, OpenView and OpenEdit, gated and ungated factbox). Not measured: a Document or List host, a host that is a page extension, OpenNew, a hidden part, a ListPart, a host with a trigger-less close, a test codeunit other than the one that opened the page, a TestPage that is a global variable.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr1983:"PGA HA Held Across Tests"/F02_QcHostOpenView_LeftOpenAtTestEnd_Gated_NextTestSecondHost"#,
            r#"corpus-pr1983:"PGA HA Held Across Tests"/F04_QcHostOpenEdit_LeftOpenAtTestEnd_Gated_NextTestSecondHost"#,
            r#"corpus-pr1983:"PGA HA Held Across Tests"/F06_QcHostOpenView_LeftOpenAtTestEnd_Ungated_NextTestSecondHost"#,
            r#"corpus-pr1983:"PGA HA Held Across Tests"/F08_PlainHostOpenView_LeftOpenAtTestEnd_Gated_NextTestSecondHost"#,
            r#"corpus-pr1983:"PGA HA Held Across Tests"/F10_PlainHostOpenView_LeftOpenAtTestEnd_Ungated_NextTestSecondHost"#,
            r#"corpus-pr1983:"PGA HA Held Across Tests"/F12_QcHostVetoes_LeftOpenAtTestEnd_Gated_NextTestSecondHost"#,
        ],
        since: "2026-12-21",
    },
}
