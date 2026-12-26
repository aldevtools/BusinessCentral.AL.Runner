GetFieldControlIdOtherPages => {
    id: "getfield-control-id-other-pages",
    assumed: "What TestPage.GetField(Id) and TestPart.GetField(Id) find by the compiler's control id answers as on a Card of its own (pinned: corpus:\"LT GFI Tests\"/Card_ReadsThroughGetField, Card_SetValueThroughGetField and CueCard_OtherContainers), also where the pinned tests read only Value of a field control, or nothing: Caption, SetValue, Visible, Enabled, Editable, AsDecimal, HideValue, ShowMandatory, ValidationErrorCount and AssertEquals on a field control of a List, a Document, a CardPart or a ListPart opened as a TestPage of its own and of a ListPart a TestPart shows; a field control of a ListPart that another page than a Card shows; the empty Value of a part, a cuegroup, a fixed or a grid on those pages; a page extension's field without an ApplicationArea by the extension's id on those pages on Business Central 27, where GetField finds it on a Card; the setter form of Value on every page; and that nothing is found by the id of a group, a repeater, an action, an area, a hidden field, a page extension's field, a host's or a part's control, or of no control, on the pages where no pinned test asks for it (al-vm pages/get_field.rs `get_field_kind_pinned`, `by_id_call`).",
    tests: "No Microsoft test.",
    probe: "Corpus PR 99999, tests/al-language/testpage/GetFieldByControlId.al, codeunit 97809: *_ReadsThroughGetField, *_SetValueThroughGetField, *_ContainersThroughGetField, *_OtherIdsThroughGetField and *_ExtensionFieldThroughGetField for a List, a Document, a CardPart, a ListPart and the ListPart a Card and a Document show, and *_ValueAssignedThroughGetField. Not measured: a ListPart in a host that is neither a Card nor a Document.",
    awaiting: Awaiting {
        issues: &[8832, 8887, 8944],
        cases: &[r#"corpus-pr99999:"LT GFI Other Kinds Tests""#],
        since: "2026-12-26",
    },
}
