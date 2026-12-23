SourcelessPartFirstCallNoSave => {
    id: "sourceless-part-first-call-no-save",
    assumed: "On a Card, ListPlus or Document TestPage the test opened with OpenEdit, while the page holds a typed, unsaved edit, the first call on a part without a source table (Value() of a part field or Visible() of the part) saves nothing: OnModifyRecord does not run at the call, the stored row keeps its value, and Close saves the edit. Only with that one CardPart on the host, the call coming next after one SetValue of a Text field with no validate code, no trigger but the host OnModifyRecord and the part OnOpenPage, no extension and no event subscriber. Every other call that reaches this place is refused; a call on a new row never reaches it (al-vm pages/unlinked_part_saves_host_edit.rs `sourceless_part_first_call`).",
    tests: "No Microsoft test. Al-runner issue 11180.",
    probe: "Corpus PR 2519 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/pages/parts/NoSourcePartTypedCall.al (codeunit 62580 \"LT NSC Tests\"): Card, ListPlus and Document hosts, the part in the content area or in FactBoxes, first call Value(), Visible() or none. The same values on all three CI versions.",
    awaiting: Awaiting {
        issues: &[11180],
        cases: &[r#"corpus-pr2519:"LT NSC Tests""#],
        since: "2026-12-23",
    },
}
