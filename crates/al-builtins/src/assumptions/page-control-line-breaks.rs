PageControlLineBreaks => {
    id: "page-control-line-breaks",
    assumed: "TestField.Value() and AssertEquals of a page field show each run of adjacent CR and LF characters of its text as one space: LF alone, CR alone, several in a row, and at the start or end of the text. This holds where all of the following are true; every other control keeps the text as it is. The page is a Card (also a page with no PageType), CardPart, ConfirmationDialog, Document, List, ListPart, ListPlus, NavigatePage, StandardDialog or Worksheet page, or it is open as a request page. The control has only the properties AboutText, AboutTitle, ApplicationArea, AssistEdit, Caption, CaptionClass, ColumnSpan, Description, DrillDown, Editable, Enabled, ExtendedDatatype (None, Url, EMail or PhoneNo), HideValue, Importance, InstructionalText, Lookup, MultiLine = false, NotBlank, QuickEntry, RowSpan, ShowCaption, ShowMandatory, Style, StyleExpr, ToolTip, Visible and Width. It is over a Text or Code page variable, or a Text or Code table field with no ExtendedDatatype but Url, or, for a Text only, an array element or one call of a procedure without arguments. A Code has no break at its ends: the assignment trims it.",
    tests: "al-runner issue 6924: the reporter's e-mail editor tests read a body field on a page. A local BC of the 28 series, minor 5, showed these cells with a standalone app.",
    probe: "Corpus pull request 2706 (branch probe-page-line-breaks, open), datatypes/report/saveas/HTShownTextTests.Codeunit.al, codeunit HT Shown Text Tests: ShownBreaks_ControlProperties, ShownBreaks_ValueSources, ShownBreaks_AssertEquals, ShownBreaks_SetValue, ShownBreaks_RequestPage, the ShownBreaks_Place_* tests (ShownBreaks_Place_NoPageType: cells None_Plain_* and None_FromTable_*), ShownBreaks_PageExtension and ShownBreaks_CodeLength; HTRenderedTextTests.Codeunit.al: FieldValue_LineBreakRunsInPlainField. The same cells were read on one local BC of the 28 series, minor 5, with a standalone app. The pinned FieldValue_LongTextWithBreaksAndMarkup says only that a field with one CR LF shows another text, not which text.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr2706:"HT Shown Text Tests""#,
            r#"corpus-pr2706:"HT Rendered Text Tests"/FieldValue_LineBreakRunsInPlainField"#,
        ],
        since: "2026-12-24",
    },
}
