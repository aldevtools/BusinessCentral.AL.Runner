table 50100 "NQ Row" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50102 "NQ Written" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
codeunit 50101 "NQ Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnNothing()
    begin
    end;
}
codeunit 50102 "NQ Bound"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NQ Publisher", 'OnNothing', '', false, false)]
    local procedure Nothing()
    begin
    end;
}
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
        Bound: Codeunit "NQ Bound";
        Flag: Boolean;

    procedure Nothing()
    begin
    end;

    procedure SetFlag()
    begin
        Flag := true;
    end;

    procedure Range()
    begin
        Rec.SetRange(Code, 'A');
    end;

    procedure Group()
    begin
        Rec.FilterGroup(2);
        Rec.SetFilter(Code, 'A');
        Rec.FilterGroup(0);
    end;

    procedure SortDown()
    begin
        Rec.SetCurrentKey(Code);
        Rec.Ascending(false);
    end;

    procedure MarkRow()
    begin
        Rec.Code := 'A';
        Rec.Mark(true);
        Clear(Rec.Code);
        Rec.MarkedOnly(true);
    end;

    procedure WriteRow()
    var
        Written: Record "NQ Written";
    begin
        Written.Code := 'W';
        Written.Insert();
    end;

    procedure WriteAndCommit()
    var
        Written: Record "NQ Written";
    begin
        Written.Code := 'W';
        Written.Insert();
        Commit();
    end;

    procedure BindOne()
    begin
        BindSubscription(Bound);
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
    Permissions = tabledata "NQ Row" = RIMD, tabledata "NQ Written" = RIMD, page "NQ List" = X, page "NQ Card" = X;
}
codeunit 50100 "NQ Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: Codeunit "Permissions Mock";

    local procedure Arrange()
    var Row: Record "NQ Row"; Extra: Record "NQ Extra"; Written: Record "NQ Written";
    begin
        Row.DeleteAll(); Extra.DeleteAll(); Written.DeleteAll();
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

    [Test]
    procedure ListAfterRange()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoListAfterRange(P);
        Denied();
    end;

    local procedure DoListAfterRange(var P: TestPage "NQ List")
    var Opening: Page "NQ List";
    begin
        Opening.Range();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure ListAfterGroup()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoListAfterGroup(P);
        Denied();
    end;

    local procedure DoListAfterGroup(var P: TestPage "NQ List")
    var Opening: Page "NQ List";
    begin
        Opening.Group();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure ListAfterSortDown()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoListAfterSortDown(P);
        Denied();
    end;

    local procedure DoListAfterSortDown(var P: TestPage "NQ List")
    var Opening: Page "NQ List";
    begin
        Opening.SortDown();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure ListAfterMarkRow()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoListAfterMarkRow(P);
        Denied();
    end;

    local procedure DoListAfterMarkRow(var P: TestPage "NQ List")
    var Opening: Page "NQ List";
    begin
        Opening.MarkRow();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure ListAfterWriteRow()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoListAfterWriteRow(P);
        Denied();
    end;

    local procedure DoListAfterWriteRow(var P: TestPage "NQ List")
    var Opening: Page "NQ List";
    begin
        Opening.WriteRow();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure ListAfterWriteAndCommit()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoListAfterWriteAndCommit(P);
        Denied();
    end;

    local procedure DoListAfterWriteAndCommit(var P: TestPage "NQ List")
    var Opening: Page "NQ List";
    begin
        Opening.WriteAndCommit();
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure ListAfterBindOne()
    var P: TestPage "NQ List";
    begin
        Arrange();
        asserterror DoListAfterBindOne(P);
        Denied();
    end;

    local procedure DoListAfterBindOne(var P: TestPage "NQ List")
    var Opening: Page "NQ List";
    begin
        Opening.BindOne();
        P.Trap();
        Opening.Run();
    end;
}
