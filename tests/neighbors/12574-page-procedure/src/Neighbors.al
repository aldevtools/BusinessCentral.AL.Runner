table 50100 "NQ Row" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50101 "NQ Extra" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
page 50100 "NQ List"
{
    PageType = List; SourceTable = "NQ Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NQ Extra";
    begin
        if Extra.Get(Rec.Code) and Flag then;
    end;

    var
        Flag: Boolean;

    procedure Nothing()
    begin
    end;

    procedure SetFlag()
    begin
        Flag := true;
    end;

    procedure Position()
    begin
        Rec.Code := 'A';
    end;

    procedure Caption2()
    begin
        CurrPage.Caption('NQ');
    end;
}
page 50101 "NQ Card"
{
    PageType = Card; SourceTable = "NQ Row"; UsageCategory = None;
    layout { area(Content) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NQ Extra";
    begin
        if Extra.Get(Rec.Code) and Flag then;
    end;

    var
        Flag: Boolean;

    procedure Nothing()
    begin
    end;

    procedure SetFlag()
    begin
        Flag := true;
    end;

    procedure Position()
    begin
        Rec.Code := 'A';
    end;

    procedure Caption2()
    begin
        CurrPage.Caption('NQ');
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
    procedure ModalHandler(var P: TestPage "NQ List")
    begin
    end;

    [Test]
    procedure ListAfterNothing()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoListAfterNothing(P);
        Denied();
    end;

    local procedure DoListAfterNothing(var P: TestPage "NQ List")
    var Opening: Page "NQ List"; Row: Record "NQ Row";
    begin
        Opening.Nothing();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure CardAfterNothing()
    var P: TestPage "NQ Card";
    begin
        Arrange();
        asserterror DoCardAfterNothing(P);
        Denied();
    end;

    local procedure DoCardAfterNothing(var P: TestPage "NQ Card")
    var Opening: Page "NQ Card"; Row: Record "NQ Row";
    begin
        Opening.Nothing();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure ListAfterSetFlag()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoListAfterSetFlag(P);
        Denied();
    end;

    local procedure DoListAfterSetFlag(var P: TestPage "NQ List")
    var Opening: Page "NQ List"; Row: Record "NQ Row";
    begin
        Opening.SetFlag();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure ListAfterCurrPageCall()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoListAfterCurrPageCall(P);
        Denied();
    end;

    local procedure DoListAfterCurrPageCall(var P: TestPage "NQ List")
    var Opening: Page "NQ List"; Row: Record "NQ Row";
    begin
        Opening.Caption2();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure ListAfterSetRecord()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoListAfterSetRecord(P);
        Denied();
    end;

    local procedure DoListAfterSetRecord(var P: TestPage "NQ List")
    var Opening: Page "NQ List"; Row: Record "NQ Row";
    begin
        Opening.SetRecord(Row);
        Opening.Nothing();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure ListAfterLookupMode()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoListAfterLookupMode(P);
        Denied();
    end;

    local procedure DoListAfterLookupMode(var P: TestPage "NQ List")
    var Opening: Page "NQ List"; Row: Record "NQ Row";
    begin
        Opening.LookupMode(true);
        Opening.Nothing();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure ModalAfterNothing()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoModalAfterNothing(P);
        Denied();
        Page.RunModal(Page::"NQ List");
    end;

    local procedure DoModalAfterNothing(var P: TestPage "NQ List")
    var Opening: Page "NQ List"; Row: Record "NQ Row";
    begin
        Opening.Nothing();
        Opening.RunModal();
    end;

    [Test]
    procedure CardPlainRun()
    var P: TestPage "NQ Card";
    begin
        Arrange();
        asserterror DoCardPlainRun(P);
        Denied();
    end;

    local procedure DoCardPlainRun(var P: TestPage "NQ Card")
    var Opening: Page "NQ Card"; Row: Record "NQ Row";
    begin
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure ListAfterPosition()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoListAfterPosition(P);
        Denied();
    end;

    local procedure DoListAfterPosition(var P: TestPage "NQ List")
    var Opening: Page "NQ List";
    begin
        Opening.Position();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure SameFrameAfterNothing()
    var P: TestPage "NQ List"; Opening: Page "NQ List";
    begin
        Arrange();
        asserterror begin
            Opening.Nothing();
            P.Trap();
            Opening.Run();
        end;
        Denied();
    end;
}
