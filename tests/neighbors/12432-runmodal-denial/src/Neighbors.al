table 50100 "NR Row" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50101 "NR Extra" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
page 50100 "NR List"
{
    PageType = List; SourceTable = "NR Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NR Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;

    procedure Nothing()
    begin
    end;
}
page 50101 "NR Card"
{
    PageType = Card; SourceTable = "NR Row"; UsageCategory = None;
    layout { area(Content) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NR Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
}
page 50102 "NR Sheet"
{
    PageType = Worksheet; SourceTable = "NR Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NR Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
}
page 50103 "NR Ext"
{
    PageType = List; SourceTable = "NR Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NR Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
}
page 50104 "NR ReadOnly"
{
    PageType = List; SourceTable = "NR Row"; UsageCategory = None; Editable = false;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NR Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
}
page 50105 "NR Closing"
{
    PageType = List; SourceTable = "NR Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NR Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
    trigger OnClosePage()
    begin
    end;
}
pageextension 50100 "NR Ext Ext" extends "NR Ext" { }
codeunit 50101 "NR Opener"
{
    trigger OnRun()
    var Opening: Page "NR List";
    begin
        Opening.RunModal();
    end;
}
permissionset 50100 "NR DENY"
{
    Assignable = true;
    Permissions = tabledata "NR Row" = RIMD, page "NR List" = X, page "NR Card" = X, page "NR Sheet" = X, page "NR Ext" = X, page "NR ReadOnly" = X, page "NR Closing" = X;
}
codeunit 50100 "NR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: Codeunit "Permissions Mock";

    local procedure Arrange()
    var Row: Record "NR Row"; Extra: Record "NR Extra";
    begin
        Row.DeleteAll(); Extra.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Extra.Code := 'A'; Extra.Insert();
        Commit();
        ClearLastError();
        Mock.Start();
        Mock.Set('NR DENY');
    end;

    local procedure Denied()
    var C: Text;
    begin
        C := GetLastErrorCode();
        Mock.Stop();
        if C <> 'DB:ClientReadDenied' then
            Error('code %1: %2', C, GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure ListHandler(var P: TestPage "NR List")
    begin
    end;

    [ModalPageHandler]
    procedure CardHandler(var P: TestPage "NR Card")
    begin
    end;

    [ModalPageHandler]
    procedure SheetHandler(var P: TestPage "NR Sheet")
    begin
    end;

    [ModalPageHandler]
    procedure ExtHandler(var P: TestPage "NR Ext")
    begin
    end;

    [ModalPageHandler]
    procedure ReadOnlyHandler(var P: TestPage "NR ReadOnly")
    begin
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure VariableRunModalSameFrame()
    var Opening: Page "NR List";
    begin
        Arrange();
        asserterror Opening.RunModal();
        Denied();
        Page.RunModal(Page::"NR List");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure VariableRunModalFromProcedure()
    begin
        Arrange();
        asserterror Modal();
        Denied();
        Page.RunModal(Page::"NR List");
    end;

    local procedure Modal()
    var Opening: Page "NR List";
    begin
        Opening.RunModal();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure StaticRunModal()
    begin
        Arrange();
        asserterror Page.RunModal(Page::"NR List");
        Denied();
        Page.RunModal(Page::"NR List");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure LookupModeRunModal()
    var Opening: Page "NR List";
    begin
        Arrange();
        Opening.LookupMode(true);
        asserterror Opening.RunModal();
        Denied();
        Page.RunModal(Page::"NR List");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure OwnProcedureThenRunModal()
    var Opening: Page "NR List";
    begin
        Arrange();
        Opening.Nothing();
        asserterror Opening.RunModal();
        Denied();
        Page.RunModal(Page::"NR List");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SetRecordThenRunModal()
    var Opening: Page "NR List"; Row: Record "NR Row";
    begin
        Arrange();
        Opening.SetRecord(Row);
        asserterror Opening.RunModal();
        Denied();
        Page.RunModal(Page::"NR List");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SecondRunModalOnOneVariable()
    var Opening: Page "NR List";
    begin
        Arrange();
        asserterror Opening.RunModal();
        ClearLastError();
        asserterror Opening.RunModal();
        Denied();
        Page.RunModal(Page::"NR List");
    end;

    [Test]
    procedure RunModalWithoutHandler()
    var Opening: Page "NR List";
    begin
        Arrange();
        asserterror Opening.RunModal();
        Denied();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure CardRunModal()
    var Opening: Page "NR Card";
    begin
        Arrange();
        asserterror Opening.RunModal();
        Denied();
        Page.RunModal(Page::"NR Card");
    end;

    [Test]
    [HandlerFunctions('SheetHandler')]
    procedure SheetRunModal()
    var Opening: Page "NR Sheet";
    begin
        Arrange();
        asserterror Opening.RunModal();
        Denied();
        Page.RunModal(Page::"NR Sheet");
    end;

    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure ExtendedRunModal()
    var Opening: Page "NR Ext";
    begin
        Arrange();
        asserterror Opening.RunModal();
        Denied();
        Page.RunModal(Page::"NR Ext");
    end;

    [Test]
    [HandlerFunctions('ReadOnlyHandler')]
    procedure NotEditableRunModal()
    var Opening: Page "NR ReadOnly";
    begin
        Arrange();
        asserterror Opening.RunModal();
        Denied();
        Page.RunModal(Page::"NR ReadOnly");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure CodeunitRunRunModal()
    begin
        Arrange();
        asserterror Codeunit.Run(Codeunit::"NR Opener");
        Denied();
        Page.RunModal(Page::"NR List");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure CodeunitRunUsedResultRunModal()
    begin
        Arrange();
        if Codeunit.Run(Codeunit::"NR Opener") then
            Error('opened');
        Denied();
        Page.RunModal(Page::"NR List");
    end;

    [ModalPageHandler]
    procedure ClosingHandler(var P: TestPage "NR Closing")
    begin
    end;

    [Test]
    [HandlerFunctions('ClosingHandler')]
    procedure CloseTriggerRunModal()
    var Opening: Page "NR Closing";
    begin
        Arrange();
        asserterror Opening.RunModal();
        Denied();
        Page.RunModal(Page::"NR Closing");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure AssignedResultRunModal()
    var Opening: Page "NR List"; Answer: Action;
    begin
        Arrange();
        asserterror Answer := Opening.RunModal();
        Denied();
        Page.RunModal(Page::"NR List");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure ComparedResultRunModal()
    var Opening: Page "NR List";
    begin
        Arrange();
        asserterror
            if Opening.RunModal() = Action::OK then
                Error('opened');
        Denied();
        Page.RunModal(Page::"NR List");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure TryFunctionRunModal()
    begin
        Arrange();
        if TryModal() then
            Error('opened');
        Denied();
        Page.RunModal(Page::"NR List");
    end;

    [TryFunction]
    local procedure TryModal()
    var Opening: Page "NR List";
    begin
        Opening.RunModal();
    end;
}
