SourcelessPartFirstCallNoSave => {
    id: "sourceless-part-first-call-no-save",
    assumed: "On a Card, ListPlus or Document TestPage the test opened with OpenEdit, while the page holds a typed, unsaved edit, the first call on a part without a source table (Value() of a part field or Visible() of the part) saves nothing: OnModifyRecord does not run at the call, the stored row keeps its value, and Close saves the edit. Only on pages, a trace procedure and an edit that read as the probe's: a host with one field, that one CardPart and an OnModifyRecord that logs; a CardPart with one Text variable its OnOpenPage sets; one stored row of a table with an Integer primary key and no code of its own (no trigger, extension or subscriber, or only that of the probe's ALT Universal), its typed Text field changed to a value that is not blank; one SetValue after OpenEdit, then the call. Every other call that reaches this place is refused. A call while the new row of OpenNew is still a draft never reaches it; after a SetValue has inserted that row, a listed call with a later unsaved edit reaches it and is refused (al-vm pages/unlinked_part_saves_host_edit.rs `sourceless_part_first_call`).",
    tests: "No Microsoft test. Al-runner issue 11180.",
    probe: "Corpus PR 2519 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/pages/parts/NoSourcePartTypedCall.al (codeunit 62580 \"LT NSC Tests\"): Card, ListPlus and Document hosts, the part in the content area or in FactBoxes, first call Value(), Visible() or none. The same values on all three CI versions.",
    awaiting: Awaiting {
        issues: &[11180],
        cases: &[r#"corpus-pr2519:"LT NSC Tests""#],
        since: "2026-12-23",
    },
}
