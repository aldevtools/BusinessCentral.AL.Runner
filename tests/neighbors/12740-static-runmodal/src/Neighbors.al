namespace NQ;

table 50100 "NQ Row" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50101 "NQ Extra" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
page 50100 "NQ List"
{
    PageType = List; SourceTable = "NQ Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NQ Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;

    procedure Nothing()
    begin
    end;
}
page 50101 "NQ Card"
{
    PageType = Card; SourceTable = "NQ Row"; UsageCategory = None;
    layout { area(Content) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NQ Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;

    procedure Nothing()
    begin
    end;
}
permissionset 50100 "NQ DENY"
{
    Assignable = true;
    Permissions = tabledata "NQ Row" = RIMD, page "NQ List" = X, page "NQ Card" = X;
}
codeunit 50100 "NQ Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: Codeunit "Permissions Mock";

    local procedure Arrange()
    var Row: Record "NQ Row"; Extra: Record "NQ Extra";
    begin
        Row.DeleteAll(); Extra.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Extra.Code := 'A'; Extra.Insert();
        Commit();
        ClearLastError();
        Mock.Start();
        Mock.Set('NQ DENY');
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
    procedure ListHandler(var P: TestPage "NQ List")
    begin
    end;

    [ModalPageHandler]
    procedure CardHandler(var P: TestPage "NQ Card")
    begin
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure StaticList()
    begin
        Arrange();
        asserterror DoStaticList();
        Denied();
    end;

    local procedure DoStaticList()
    begin
        Page.RunModal(Page::"NQ List");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure StaticListSameFrame()
    begin
        Arrange();
        asserterror Page.RunModal(Page::"NQ List");
        Denied();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure CardVariable()
    begin
        Arrange();
        asserterror DoCardVariable();
        Denied();
    end;

    local procedure DoCardVariable()
    var Opening: Page "NQ Card";
    begin
        Opening.RunModal();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure CardVariableSameFrame()
    var Opening: Page "NQ Card";
    begin
        Arrange();
        asserterror Opening.RunModal();
        Denied();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure StaticListUsed()
    begin
        Arrange();
        asserterror DoStaticListUsed();
        Denied();
    end;

    local procedure DoStaticListUsed()
    var A: Action;
    begin
        A := Page.RunModal(Page::"NQ List");
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure CardVariableUsed()
    begin
        Arrange();
        asserterror DoCardVariableUsed();
        Denied();
    end;

    local procedure DoCardVariableUsed()
    var Opening: Page "NQ Card"; A: Action;
    begin
        A := Opening.RunModal();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure StaticListWithRecord()
    begin
        Arrange();
        asserterror DoStaticListWithRecord();
        Denied();
    end;

    local procedure DoStaticListWithRecord()
    var Row: Record "NQ Row";
    begin
        Page.RunModal(Page::"NQ List", Row);
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure StaticCard()
    begin
        Arrange();
        asserterror DoStaticCard();
        Denied();
    end;

    local procedure DoStaticCard()
    begin
        Page.RunModal(Page::"NQ Card");
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure CardAfterProcedure()
    begin
        Arrange();
        asserterror DoCardAfterProcedure();
        Denied();
    end;

    local procedure DoCardAfterProcedure()
    var Opening: Page "NQ Card";
    begin
        Opening.Nothing();
        Opening.RunModal();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure StaticListByName()
    begin
        Arrange();
        asserterror Page.RunModal('NQ."NQ List"');
        Denied();
    end;
}
