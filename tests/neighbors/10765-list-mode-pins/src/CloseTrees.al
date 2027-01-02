// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpage-close-method
// Scope: in-scope (Cloud-compatible)
// Fixtures used: Probe Observer (codeunit 69160), the day pages, log and walker of PnF06FindListMoves.al
// BC versions: 27.5+
//
// Area: the Close read after Previous on the top row held, in the page trees and after the opens PnF06FindListMoves.al leaves out: a list
// opened for edit and switched with View, a list with a FactBox, and a host with a second part
// or with Editable = false. Each by Close and by OK.
// local object: the parts of the two pages and their triggers are what is under test
page 70190 "TP Close Tree Fact"
{
    PageType = CardPart;
    SourceTable = "LT SF Day Host";

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('FB' + Rec.Code);
    end;

    var
        Log: Codeunit "LT PnF FL Log";
}

page 70191 "TP Close Tree List"
{
    PageType = List;
    SourceTable = "LT SF Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Fact; "TP Close Tree Fact") { ApplicationArea = All; }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;

    var
        Walker: Codeunit "TP FL Wide Day Walker";
        Log: Codeunit "LT PnF FL Log";
        Pos: Date;
}

page 70193 "TP Close Tree Edit List"
{
    PageType = List;
    SourceTable = "LT SF Day Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;

    var
        Walker: Codeunit "TP FL Wide Day Walker";
        Log: Codeunit "LT PnF FL Log";
        Pos: Date;
}

page 70192 "TP Close Tree Host"
{
    PageType = ListPlus;
    SourceTable = "LT SF Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "TP FL Wide Day Part") { ApplicationArea = All; }
            part(Fact; "TP Close Tree Fact") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec.Code);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('HQ');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('HC');
    end;

    var
        Log: Codeunit "LT PnF FL Log";
}

page 70194 "TP Close Tree Locked Host"
{
    PageType = ListPlus;
    SourceTable = "LT SF Day Host";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "TP FL Wide Day Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec.Code);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('HQ');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('HC');
    end;

    var
        Log: Codeunit "LT PnF FL Log";
}

codeunit 70190 "TP Close Tree Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "LT PnF FL Log";

    local procedure Initialize()
    var
        HostRow: Record "LT SF Day Host";
        Walker: Codeunit "TP FL Wide Day Walker";
    begin
        Observer.Discard();
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetDays(60, 30);
        Log.Take();
    end;

    // Rows on days 1 to 60, opened on day 30: 20 times Previous reaches the top row held (day 10), Previous on it steps up to day 1.
    local procedure UpFromTheTopRowHeld(): Text
    begin
        exit(PadStr('', 21, 'P'));
    end;

    [Test]
    procedure EditList_OpenView_StepUp_Close()
    var
        P: TestPage "TP Close Tree Edit List";
    begin
        Initialize();
        P.OpenView();
        WalkEditList(P, UpFromTheTopRowHeld(), true);
        Observer.Observe('close', Log.Take());
        Observer.Expect('day', '10');
        Observer.Expect('close', 'R10;Q;C;');
        Observer.Verify();
    end;

    [Test]
    procedure EditList_OpenView_StepUp_Ok()
    var
        P: TestPage "TP Close Tree Edit List";
    begin
        Initialize();
        P.OpenView();
        WalkEditList(P, UpFromTheTopRowHeld(), false);
        Observer.Observe('close', Log.Take());
        Observer.Expect('day', '10');
        Observer.Expect('close', 'R10;Q;C;');
        Observer.Verify();
    end;

    [Test]
    procedure EditList_TwentyPreviousThenView_StepUp_Close()
    var
        P: TestPage "TP Close Tree Edit List";
        I: Integer;
    begin
        Initialize();
        P.OpenEdit();
        for I := 1 to 20 do
            P.Previous();
        P.View().Invoke();
        WalkEditList(P, 'P', true);
        Observer.Observe('close', Log.Take());
        Observer.Expect('day', '10');
        Observer.Expect('close', 'R10;Q;C;');
        Observer.Verify();
    end;

    [Test]
    procedure EditList_TwentyPreviousThenView_StepUp_Ok()
    var
        P: TestPage "TP Close Tree Edit List";
        I: Integer;
    begin
        Initialize();
        P.OpenEdit();
        for I := 1 to 20 do
            P.Previous();
        P.View().Invoke();
        WalkEditList(P, 'P', false);
        Observer.Observe('close', Log.Take());
        Observer.Expect('day', '10');
        Observer.Expect('close', 'R10;Q;C;');
        Observer.Verify();
    end;

    [Test]
    procedure ListWithFactBox_OpenView_StepUp_Close()
    var
        P: TestPage "TP Close Tree List";
    begin
        Initialize();
        P.OpenView();
        WalkFactList(P, UpFromTheTopRowHeld(), true);
        Observer.Observe('close', Log.Take());
        Observer.Expect('day', '10');
        Observer.Expect('close', 'R10;Q;C;');
        Observer.Verify();
    end;

    [Test]
    procedure ListWithFactBox_OpenView_StepUp_Ok()
    var
        P: TestPage "TP Close Tree List";
    begin
        Initialize();
        P.OpenView();
        WalkFactList(P, UpFromTheTopRowHeld(), false);
        Observer.Observe('close', Log.Take());
        Observer.Expect('day', '10');
        Observer.Expect('close', 'R10;Q;C;');
        Observer.Verify();
    end;

    [Test]
    procedure HostWithTwoParts_Trap_StepUp_Close()
    var
        P: TestPage "TP Close Tree Host";
    begin
        Initialize();
        P.Trap();
        Page.Run(Page::"TP Close Tree Host", HostA());
        WalkTwoPartHost(P, UpFromTheTopRowHeld(), true);
        Observer.Observe('close', Log.Take());
        Observer.Expect('day', '10');
        Observer.Expect('close', 'R10;HQ;HC;');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('TwoPartHostHandler')]
    procedure HostWithTwoParts_RunModal_StepUp_Ok()
    begin
        Initialize();
        Page.RunModal(Page::"TP Close Tree Host", HostA());
        Observer.Observe('close', Log.Take());
        Observer.Expect('day', '10');
        Observer.Expect('close', 'R10;HQ;HC;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure TwoPartHostHandler(var P: TestPage "TP Close Tree Host")
    begin
        WalkTwoPartHost(P, UpFromTheTopRowHeld(), false);
    end;

    [Test]
    procedure LockedHost_Trap_StepUp_Close()
    var
        P: TestPage "TP Close Tree Locked Host";
    begin
        Initialize();
        P.Trap();
        Page.Run(Page::"TP Close Tree Locked Host", HostA());
        WalkLockedHost(P, UpFromTheTopRowHeld(), true);
        Observer.Observe('close', Log.Take());
        Observer.Expect('day', '10');
        Observer.Expect('close', 'R10;HQ;HC;');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('LockedHostHandler')]
    procedure LockedHost_RunModal_StepUp_Ok()
    begin
        Initialize();
        Page.RunModal(Page::"TP Close Tree Locked Host", HostA());
        Observer.Observe('close', Log.Take());
        Observer.Expect('day', '10');
        Observer.Expect('close', 'R10;HQ;HC;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure LockedHostHandler(var P: TestPage "TP Close Tree Locked Host")
    begin
        WalkLockedHost(P, UpFromTheTopRowHeld(), false);
    end;

    local procedure HostA() HostRow: Record "LT SF Day Host"
    begin
        HostRow.SetRange(Code, 'A');
    end;

    local procedure WalkEditList(var P: TestPage "TP Close Tree Edit List"; Moves: Text; ByClose: Boolean)
    var
        I: Integer;
    begin
        for I := 1 to StrLen(Moves) do
            case Moves[I] of
                'N':
                    P.Next();
                'P':
                    P.Previous();
            end;
        Observer.Observe('day', P."Day No.".Value());
        Log.Take();
        if ByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;

    local procedure WalkFactList(var P: TestPage "TP Close Tree List"; Moves: Text; ByClose: Boolean)
    var
        I: Integer;
    begin
        for I := 1 to StrLen(Moves) do
            case Moves[I] of
                'N':
                    P.Next();
                'P':
                    P.Previous();
            end;
        Observer.Observe('day', P."Day No.".Value());
        Log.Take();
        if ByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;

    local procedure WalkTwoPartHost(var P: TestPage "TP Close Tree Host"; Moves: Text; ByClose: Boolean)
    var
        I: Integer;
    begin
        for I := 1 to StrLen(Moves) do
            case Moves[I] of
                'N':
                    P.Lines.Next();
                'P':
                    P.Lines.Previous();
            end;
        Observer.Observe('day', P.Lines."Day No.".Value());
        Log.Take();
        if ByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;

    local procedure WalkLockedHost(var P: TestPage "TP Close Tree Locked Host"; Moves: Text; ByClose: Boolean)
    var
        I: Integer;
    begin
        for I := 1 to StrLen(Moves) do
            case Moves[I] of
                'N':
                    P.Lines.Next();
                'P':
                    P.Lines.Previous();
            end;
        Observer.Observe('day', P.Lines."Day No.".Value());
        Log.Take();
        if ByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;
}
