// Neighbors of al-runner issue 10469: close code around Previous on the top row a list holds after its open read stepped back,
// and the moves after a part's own CurrPage.Update asked from its host control's OnValidate. The corpus probe of the issue does
// not measure these shapes: each test fails with what it observed (`observed: ...`), so the neighbor check compares the
// observations of main and head. Logs: F, N, R of the walker, U(<code>) of the part's Refill, and the marks of the close triggers.
// The tests whose outcome main and head share come first: a test that runs after a refused one names that refusal. The list's
// own CurrPage.Update cells come last: main and head refuse its refresh alike.

codeunit 98068 "NB10469 Neighbor Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10469 Log";
        Walker: Codeunit "NB10469 Day Walker";
        Steps: Text;
        Seen: Text;

    // The host's own CurrPage.Update(false) in the OnValidate that refilled the part: the host's refresh reads the part again
    // from its open, so the rows it held are read again. Head keeps main's behavior.
    [Test]
    [HandlerFunctions('UpdateHostHandler')]
    procedure UpdateHost_RunModal_Refill_ThenTwentyOnePrevious_Ok()
    begin
        SeedHostRows(30);
        Steps := 'R';
        Page.RunModal(Page::"NB10469 Update Host", HostRowA());
        Error('observed: %1 close=%2', Seen, Log.Take());
    end;

    // A refill of a part that holds no rows above its window (opened on day 1 of 60): head keeps main's behavior.
    [Test]
    [HandlerFunctions('PlainHostHandler')]
    procedure PlainHost_RunModal_OpenOnDayOne_Refill_Ok()
    begin
        SeedHostRows(1);
        Page.RunModal(Page::"NB10469 Plain Host", HostRowA());
        Error('observed: %1 close=%2', Seen, Log.Take());
    end;

    // Previous after the part's own CurrPage.Update(false) from the host control's OnValidate, which main leaves waiting: head
    // refuses the move (BC reads the part again first, al-runner issue 10401).
    [Test]
    [HandlerFunctions('PlainHostHandler')]
    procedure PlainHost_RunModal_Refill_ThenTwentyOnePrevious_Ok()
    begin
        SeedHostRows(30);
        Steps := 'P';
        Page.RunModal(Page::"NB10469 Plain Host", HostRowA());
        Error('observed: %1 close=%2', Seen, Log.Take());
    end;

    // Previous after the part's own CurrPage.Update(false) from the host control's OnValidate that changes no rows (no
    // DeleteAll): main leaves the refresh waiting and moves over the rows held; head refuses the move while it waits.
    [Test]
    [HandlerFunctions('TouchHostHandler')]
    procedure TouchHost_RunModal_UpdateNoRowChange_ThenTwentyOnePrevious_Ok()
    begin
        SeedHostRows(30);
        Page.RunModal(Page::"NB10469 Touch Host", HostRowA());
        Error('observed: %1 close=%2', Seen, Log.Take());
    end;

    // OnQueryClosePage refuses the close after Previous on the top row held: the page stays open. Head refuses the close.
    [Test]
    procedure VetoList_TwentyOnePrevious_Close()
    var
        List: TestPage "NB10469 Veto List";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        Seen := Walk(List, 21);
        List.Close();
        Error('observed: %1 close=%2', Seen, Log.Take());
    end;

    // A page extension's OnClosePage on a list: not measured. Head refuses the Previous that steps up.
    [Test]
    procedure ExtCloseList_TwentyOnePrevious_Close()
    var
        List: TestPage "NB10469 Ext Close List";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        Seen := WalkExt(List, 21);
        List.Close();
        Error('observed: %1 close=%2', Seen, Log.Take());
    end;

    // A subscriber of OnClosePageEvent of a list: not measured. Head refuses the Previous that steps up.
    [Test]
    procedure SubscribedList_TwentyOnePrevious_Close()
    var
        List: TestPage "NB10469 Subscribed List";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        Seen := WalkSubscribed(List, 21);
        List.Close();
        Error('observed: %1 close=%2', Seen, Log.Take());
    end;

    local procedure SeedHostRows(StartDayNo: Integer)
    var
        HostRow: Record "NB10469 Day Host Row";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        if StartDayNo = 1 then
            Walker.SetDays(60, 1)
        else
            Walker.SetDays(60, 30);
        Log.Take();
        Steps := '';
        Seen := '';
    end;

    local procedure HostRowA() HostRow: Record "NB10469 Day Host Row"
    begin
        HostRow.SetRange(Code, 'A');
    end;

    local procedure Walk(var List: TestPage "NB10469 Veto List"; Count: Integer) Result: Text
    var
        I: Integer;
    begin
        for I := 1 to Count do
            Result += Format(List.Previous()) + ',';
        Result += List."Day No.".Value() + '|' + Log.Take();
    end;

    local procedure WalkExt(var List: TestPage "NB10469 Ext Close List"; Count: Integer) Result: Text
    var
        I: Integer;
    begin
        for I := 1 to Count do
            Result += Format(List.Previous()) + ',';
        Result += List."Day No.".Value() + '|' + Log.Take();
    end;

    local procedure WalkSubscribed(var List: TestPage "NB10469 Subscribed List"; Count: Integer) Result: Text
    var
        I: Integer;
    begin
        for I := 1 to Count do
            Result += Format(List.Previous()) + ',';
        Result += List."Day No.".Value() + '|' + Log.Take();
    end;

    // The list's own CurrPage.Update(false) from its action, after 20 Previous (OpenView): the refresh lands when the action
    // returns. Head keeps main's result; the guard for a refresh that still waits does not fire.
    [Test]
    procedure UpdateList_TwentyPrevious_OwnActionUpdate_ThenPrevious()
    begin
        Error('observed: %1', UpdateListWalk(false));
    end;

    // The list's own CurrPage.Update(false) from its control's OnValidate (OpenEdit, which SetValue needs), after 20 Previous.
    // Head keeps main's result.
    [Test]
    procedure UpdateList_TwentyPrevious_OwnControlUpdate_ThenPrevious()
    begin
        Error('observed: %1', UpdateListWalk(true));
    end;

    local procedure UpdateListWalk(FromControl: Boolean) Result: Text
    var
        List: TestPage "NB10469 Update List";
        I: Integer;
    begin
        Walker.SetDays(60, 30);
        if FromControl then
            List.OpenEdit()
        else
            List.OpenView();
        Log.Take();
        for I := 1 to 20 do
            Result += Format(List.Previous()) + ',';
        if FromControl then
            List.Note.SetValue('x')
        else
            List.Refresh.Invoke();
        Result += List."Day No.".Value() + '|' + Log.Take() + ' ';
        Result += Format(List.Previous()) + ',' + List."Day No.".Value() + '|' + Log.Take();
        List.Close();
        Result += ' close=' + Log.Take();
    end;

    // The ModalPageHandler leaves the host open after Previous on the top row its part held: the runtime closes it, a close no
    // cell measures. Head refuses it.
    [Test]
    [HandlerFunctions('LeaveCloseHostOpen')]
    procedure CloseHost_RunModal_HandlerLeavesItOpen()
    var
        HostRow: Record "NB10469 Day Host Row";
    begin
        SeedHostRows(30);
        HostRow.SetRange(Code, 'A');
        Page.RunModal(Page::"NB10469 Close Host", HostRow);
        Error('observed: %1 close=%2', Seen, Log.Take());
    end;

    [ModalPageHandler]
    procedure LeaveCloseHostOpen(var Host: TestPage "NB10469 Close Host")
    var
        I: Integer;
    begin
        Log.Take();
        for I := 1 to 21 do
            Seen += Format(Host.Lines.Previous()) + ',';
        Seen += Host.Lines."Day No.".Value() + '|' + Log.Take();
    end;

    [ModalPageHandler]
    procedure UpdateHostHandler(var Host: TestPage "NB10469 Update Host")
    var
        I: Integer;
    begin
        Log.Take();
        Host.RefillCode.SetValue('R');
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take() + ' ';
        for I := 1 to 21 do
            Seen += Format(Host.Lines.Previous()) + ',';
        Seen += Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure TouchHostHandler(var Host: TestPage "NB10469 Touch Host")
    var
        I: Integer;
    begin
        Log.Take();
        Host.Touch.SetValue(1);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take() + ' ';
        for I := 1 to 21 do
            Seen += Format(Host.Lines.Previous()) + ',';
        Seen += Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PlainHostHandler(var Host: TestPage "NB10469 Plain Host")
    var
        I: Integer;
    begin
        Log.Take();
        Host.RefillCode.SetValue('R');
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take() + ' ';
        if Steps = 'P' then
            for I := 1 to 21 do
                Seen += Format(Host.Lines.Previous()) + ',';
        Seen += Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.OK().Invoke();
    end;
}

// A day list whose OnQueryClosePage refuses the close.
page 98069 "NB10469 Veto List"
{
    PageType = List;
    SourceTable = "NB10469 Day Row";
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
        exit(false);
    end;

    var
        Walker: Codeunit "NB10469 Day Walker";
        Log: Codeunit "NB10469 Log";
        Pos: Date;
}

// A day list with no close trigger of its own; page extension 98071 adds OnClosePage.
page 98070 "NB10469 Ext Close List"
{
    PageType = List;
    SourceTable = "NB10469 Day Row";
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

    var
        Walker: Codeunit "NB10469 Day Walker";
        Pos: Date;
}

pageextension 98071 "NB10469 Ext Close List Close" extends "NB10469 Ext Close List"
{
    trigger OnClosePage()
    begin
        Log.Add('XC');
    end;

    var
        Log: Codeunit "NB10469 Log";
}

// A day list with no close trigger; codeunit 98072 subscribes to its OnClosePageEvent.
page 98073 "NB10469 Subscribed List"
{
    PageType = List;
    SourceTable = "NB10469 Day Row";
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

    var
        Walker: Codeunit "NB10469 Day Walker";
        Pos: Date;
}

codeunit 98072 "NB10469 Close Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB10469 Subscribed List", 'OnClosePageEvent', '', false, false)]
    local procedure OnClosePage()
    var
        Log: Codeunit "NB10469 Log";
    begin
        Log.Add('SC');
    end;
}

// A host whose refill control also asks for the host's own CurrPage.Update(false).
page 98074 "NB10469 Update Host"
{
    PageType = ListPlus;
    SourceTable = "NB10469 Day Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(RefillCode; RefillCode)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(Format(RefillCode));
                        CurrPage.Update(false);
                    end;
                }
            }
            part(Lines; "NB10469 Day Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec.Code);
    end;

    var
        RefillCode: Enum "NB10469 Refill Code";
}

// A host with a refill control and no close code.
page 98075 "NB10469 Plain Host"
{
    PageType = ListPlus;
    SourceTable = "NB10469 Day Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(RefillCode; RefillCode)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(Format(RefillCode));
                    end;
                }
            }
            part(Lines; "NB10469 Day Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec.Code);
    end;

    var
        RefillCode: Enum "NB10469 Refill Code";
}

// A day list with an action and a control whose OnValidate each call CurrPage.Update(false).
page 98076 "NB10469 Update List"
{
    PageType = List;
    SourceTable = "NB10469 Day Row";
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
                field("Day No."; Rec."Day No.") { ApplicationArea = All; Editable = false; }
                field(Note; Note)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Refresh)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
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

    var
        Walker: Codeunit "NB10469 Day Walker";
        Pos: Date;
        Note: Text[30];
}

// A copy of the probe's day part whose Touch asks its own CurrPage.Update(false) and changes no rows.
page 98077 "NB10469 Touch Part"
{
    PageType = ListPart;
    SourceTable = "NB10469 Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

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

    var
        Walker: Codeunit "NB10469 Day Walker";
        Pos: Date;

    procedure Touch()
    begin
        CurrPage.Update(false);
    end;
}

// A host whose control's OnValidate asks the part's own CurrPage.Update(false), with no refill.
page 98078 "NB10469 Touch Host"
{
    PageType = ListPlus;
    SourceTable = "NB10469 Day Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(Touch; Touch)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Touch();
                    end;
                }
            }
            part(Lines; "NB10469 Touch Part")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        Touch: Integer;
}
