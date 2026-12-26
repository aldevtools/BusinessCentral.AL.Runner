// Neighbors of runner PR 11679, review round 3: a close of a page with a Blob field no stream wrote, where the rule of
// page-unwritten-blob-no-change-other-page stays out, so main and the head answer the same without an id.
table 79995 "NR4 Row"
{
    fields { field(1; Code; Code[10]) { } field(2; Name; Text[30]) { } field(3; Data; Blob) { } }
    keys { key(PK; Code) { } }
}
page 79996 "NR4 Card"
{
    PageType = Card; SourceTable = "NR4 Row"; ModifyAllowed = false; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Name; Rec.Name) { } field(V; V) { } } }
    var V: Text[30];
}
page 79994 "NR4 Extended"
{
    PageType = Document; SourceTable = "NR4 Row"; ModifyAllowed = false; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Name; Rec.Name) { } field(V; V) { } } }
    var V: Text[30];
}
page 79997 "NR4 Dialog"
{
    PageType = StandardDialog; SourceTable = "NR4 Row"; ModifyAllowed = false; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Name; Rec.Name) { } field(V; V) { } } }
    var V: Text[30];
}
pageextension 79995 "NR4 Ext" extends "NR4 Extended"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end;
}
codeunit 79993 "NR4 Tests"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "NR4 Row";
    begin
        R.DeleteAll();
        R.Code := 'A'; R.Name := 'one'; R.Insert();
        Commit();
    end;

    [Test]
    [HandlerFunctions('CloseExtended')]
    procedure ExtendedModalClose()
    var P: Page "NR4 Extended";
    begin
        Seed();
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Page cannot be saved.' then Error(GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure CloseExtended(var P: TestPage "NR4 Extended")
    begin
        P.V.SetValue('x');
        P.Close();
    end;

    [Test]
    procedure OkAfterOpenEdit()
    var P: TestPage "NR4 Card";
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
    var P: Page "NR4 Dialog";
    begin
        Seed();
        Expect(Format(P.RunModal()), 'Cancel');
    end;

    [Test]
    [HandlerFunctions('Dialog')]
    procedure LookupDialogCancel()
    var P: Page "NR4 Dialog";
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
        Page.Run(Page::"NR4 Card");
    end;

    [Test]
    [HandlerFunctions('Run')]
    procedure PageRunClose()
    begin
        Seed();
        Way := 'Close';
        asserterror Page.Run(Page::"NR4 Card");
        Expect(GetLastErrorText(), 'Page cannot be saved.');
    end;

    [Test]
    procedure TrappedClose()
    var P: TestPage "NR4 Card";
    begin
        Seed();
        P.Trap();
        Page.Run(Page::"NR4 Card");
        P.V.SetValue('x');
        asserterror P.Close();
        Expect(GetLastErrorText(), 'Page cannot be saved.');
    end;

    local procedure RunCard(Lookup: Boolean; Action: Text): Text
    var P: Page "NR4 Card";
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
    procedure Card(var P: TestPage "NR4 Card")
    begin
        P.V.SetValue('x');
        if Way = 'OK' then P.OK().Invoke() else P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure Dialog(var P: TestPage "NR4 Dialog")
    begin
        P.V.SetValue('x');
        P.Cancel().Invoke();
    end;

    [PageHandler]
    procedure Run(var P: TestPage "NR4 Card")
    begin
        P.V.SetValue('x');
        if Way = 'OK' then P.OK().Invoke() else P.Close();
    end;

    var Way: Text;
}
