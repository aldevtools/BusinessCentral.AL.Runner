//! A Blob no stream wrote at a close: where the change's rule (assumption page-unwritten-blob-no-change-other-page) stays out,
//! so that the close keeps its earlier answer: a TestPage.Close() in a ModalPageHandler of a page with an extension
//! OnQueryClosePage (not measured: the save error), and an OK on a page the test opened, which raises no save error.

use al_builtins::assumptions::Assumption;
use al_testkit::outcomes_and_marks_alone_in;
use al_testrun::Outcome;

const SRC: &str = r#"
table 69995 "UB Row"
{
    fields { field(1; Code; Code[10]) { } field(2; Name; Text[30]) { } field(3; Data; Blob) { } }
    keys { key(PK; Code) { } }
}
page 69996 "UB Card"
{
    PageType = Card; SourceTable = "UB Row"; ModifyAllowed = false; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Name; Rec.Name) { } field(V; V) { } } }
    var V: Text[30];
}
page 69994 "UB Extended"
{
    PageType = Document; SourceTable = "UB Row"; ModifyAllowed = false; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Name; Rec.Name) { } field(V; V) { } } }
    var V: Text[30];
}
pageextension 69995 "UB Ext" extends "UB Extended"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end;
}
codeunit 69993 T
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "UB Row";
    begin
        R.Code := 'A'; R.Name := 'one'; R.Insert();
        Commit();
    end;

    [Test]
    [HandlerFunctions('CloseExtended')]
    procedure ExtendedModalClose()
    var P: Page "UB Extended";
    begin
        Seed();
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Page cannot be saved.' then Error(GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure CloseExtended(var P: TestPage "UB Extended")
    begin
        P.V.SetValue('x');
        P.Close();
    end;

    [Test]
    procedure OkAfterOpenEdit()
    var P: TestPage "UB Card";
    begin
        Seed();
        P.OpenEdit();
        P.V.SetValue('x');
        P.OK().Invoke();
        if P.Name.Value() <> 'one' then Error(P.Name.Value());
    end;
}
"#;

#[test]
fn a_close_the_rule_does_not_cover_keeps_its_answer_and_takes_no_id() {
    let ran = outcomes_and_marks_alone_in(SRC, "T");
    assert_eq!(ran.len(), 2);
    for (test, outcome, marks) in ran {
        assert_eq!(outcome, Outcome::Pass, "{test}");
        assert!(
            !marks.contains(&Assumption::PageUnwrittenBlobNoChangeOtherPage),
            "{test}: {marks:?}"
        );
    }
}
