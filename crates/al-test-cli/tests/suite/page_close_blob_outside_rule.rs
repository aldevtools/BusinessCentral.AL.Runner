//! A Blob no stream wrote at a close: where the change's rule (assumption page-unwritten-blob-no-change-other-page) stays out,
//! so that the close keeps its earlier answer:
//! - not measured: a TestPage.Close() in a ModalPageHandler of a page with an extension OnQueryClosePage, a page run by
//!   `Page.Run` and a page the test trapped (the save error);
//! - the earlier answer is BC's already: an OK on a page the test opened, and a modal close with the action the platform uses
//!   for a page the handler left open (BC 28.5, corpus PR 2705: Card_OK_P_V, Card_Cancel_L_V, StandardDialog_Cancel_P_V).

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
page 69997 "UB Dialog"
{
    PageType = StandardDialog; SourceTable = "UB Row"; ModifyAllowed = false; ApplicationArea = All; UsageCategory = None;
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
        // The cells end at the OK. That the page can still be read is the runner's answer without the Blob rule, kept here.
        if P.Name.Value() <> 'one' then Error(P.Name.Value());
    end;

    [Test]
    [HandlerFunctions('Card')]
    procedure ModalOk() begin Expect(RunCard(false, 'OK'), 'OK'); end;

    [Test]
    [HandlerFunctions('Card')]
    procedure LookupCancel() begin Expect(RunCard(true, 'Cancel'), 'LookupCancel'); end;

    [Test]
    [HandlerFunctions('Dialog')]
    procedure DialogCancel()
    var P: Page "UB Dialog";
    begin
        Seed();
        Expect(Format(P.RunModal()), 'Cancel');
    end;

    [Test]
    [HandlerFunctions('Dialog')]
    procedure LookupDialogCancel()
    var P: Page "UB Dialog";
    begin
        Seed();
        P.LookupMode(true);
        Expect(Format(P.RunModal()), 'LookupCancel');
    end;

    [Test]
    [HandlerFunctions('Run')]
    procedure PageRunOk()
    begin
        Seed();
        Way := 'OK';
        Page.Run(Page::"UB Card");
    end;

    [Test]
    [HandlerFunctions('Run')]
    procedure PageRunClose()
    begin
        Seed();
        Way := 'Close';
        asserterror Page.Run(Page::"UB Card");
        Expect(GetLastErrorText(), 'Page cannot be saved.');
    end;

    [Test]
    procedure TrappedClose()
    var P: TestPage "UB Card";
    begin
        Seed();
        P.Trap();
        Page.Run(Page::"UB Card");
        P.V.SetValue('x');
        asserterror P.Close();
        Expect(GetLastErrorText(), 'Page cannot be saved.');
    end;

    local procedure RunCard(Lookup: Boolean; Action: Text): Text
    var P: Page "UB Card";
    begin
        Seed();
        Way := Action;
        P.LookupMode(Lookup);
        exit(Format(P.RunModal()));
    end;

    local procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then Error('%1, not %2', Actual, Expected);
    end;

    [ModalPageHandler]
    procedure Card(var P: TestPage "UB Card")
    begin
        P.V.SetValue('x');
        if Way = 'OK' then P.OK().Invoke() else P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure Dialog(var P: TestPage "UB Dialog")
    begin
        P.V.SetValue('x');
        P.Cancel().Invoke();
    end;

    [PageHandler]
    procedure Run(var P: TestPage "UB Card")
    begin
        P.V.SetValue('x');
        if Way = 'OK' then P.OK().Invoke() else P.Close();
    end;

    var Way: Text;
}
"#;

#[test]
fn a_close_the_rule_does_not_cover_keeps_its_answer_and_takes_no_id() {
    let ran = outcomes_and_marks_alone_in(SRC, "T");
    assert_eq!(ran.len(), 9);
    let wrong: Vec<_> = ran
        .iter()
        .filter(|(_, outcome, marks)| {
            *outcome != Outcome::Pass || marks.contains(&Assumption::PageUnwrittenBlobNoChangeOtherPage)
        })
        .collect();
    assert!(wrong.is_empty(), "{wrong:?}");
}
