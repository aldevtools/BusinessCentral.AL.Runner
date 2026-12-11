// The cells' shape with every object a copy of the same name, but the log's Add also subscribes to an event of
// "NB10656 Publisher" (review of al-runner PR 10673, 2026-12-11): the log no longer reads as the probe's, so main's one read,
// with no event raised and with one raised between Log.Clear() and the reopen.
namespace NB10656.Sub;

codeunit 70678 "NB10656 Publisher"
{
    procedure Raise(Entry: Text)
    begin
        OnLog(Entry);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnLog(Entry: Text)
    begin
    end;
}

codeunit 70679 "NB10656 Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        FirstRowId: Guid;
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    procedure SetMode(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Mode := NewMode;
    end;

    procedure Clear()
    begin
        Entries := '';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB10656 Publisher", 'OnLog', '', false, false)]
    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Dump(): Text
    begin
        exit(Entries);
    end;

    procedure FindsInOpen(): Boolean
    begin
        exit(Mode = Mode::FirstRow);
    end;

    procedure Fill(var Row: Record "NB10656 Row")
    var
        Buffer: Record "NB10656 Row" temporary;
    begin
        if Mode = Mode::CopyShared then begin
            Insert(Buffer, 'R1', 'alpha');
            Insert(Buffer, 'R2', 'bravo');
            Insert(Buffer, 'R3', 'charlie');
            Buffer.FindFirst();
            Row.Copy(Buffer, true);
            exit;
        end;
        case Mode of
            Mode::OneRow, Mode::OneRowFirst:
                Insert(Row, 'R1', 'alpha');
            Mode::Reverse, Mode::ReverseFindEq:
                begin
                    Insert(Row, 'R3', 'charlie');
                    Insert(Row, 'R2', 'bravo');
                    Insert(Row, 'R1', 'alpha');
                end;
            else begin
                Insert(Row, 'R1', 'alpha');
                Insert(Row, 'R2', 'bravo');
                Insert(Row, 'R3', 'charlie');
            end;
        end;
        Position(Row);
    end;

    procedure Position(var Row: Record "NB10656 Row")
    begin
        case Mode of
            Mode::FirstRow, Mode::OneRowFirst:
                Row.FindFirst();
            Mode::SecondRow:
                Row.Get('R2');
            Mode::GetFirst:
                Row.Get('R1');
            Mode::Filtered:
                begin
                    Row.SetRange("No.", 'R2', 'R3');
                    Row.FindFirst();
                end;
            Mode::FindMinus:
                Row.Find('-');
            Mode::FindSetFirst:
                Row.FindSet();
            Mode::LastBack:
                begin
                    Row.FindLast();
                    Row.Next(-1);
                    Row.Next(-1);
                end;
            Mode::BySystemId:
                Row.GetBySystemId(FirstRowId);
            Mode::ReverseFindEq:
                Row.Find('=');
        end;
    end;

    procedure InsertRows(var Row: Record "NB10656 Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB10656 Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
        if No = 'R1' then
            FirstRowId := Row.SystemId;
    end;

    procedure Find(var Row: Record "NB10656 Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB10656 Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

page 70680 "NB10656 Part"
{
    PageType = ListPart;
    SourceTable = "NB10656 Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB10656 Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB10656 Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB10656 Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB10656 Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB10656 Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure UpdateNoSave()
    var
        Log: Codeunit "NB10656 Log";
    begin
        Log.Add('P:Update');
        CurrPage.Update(false);
    end;
}

page 70681 "NB10656 Host Update"
{
    PageType = Card;
    SourceTable = "NB10656 Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB10656 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.UpdateNoSave();
    end;
}

codeunit 70682 "NB10656 Sub Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;
        Publisher: Codeunit "NB10656 Publisher";

    local procedure Initialize()
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // Add subscribes, no event raised: main's one read.
    [Test]
    procedure Update_LogAddSubscribes_NoEvent_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize();
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // Add subscribes, the event raised before the reopen: its entry first, then main's one read.
    [Test]
    procedure Update_LogAddSubscribes_EventBeforeReopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize();
        H.OpenView();
        H.Close();
        Log.Clear();
        Publisher.Raise('E');
        H.OpenView();
        Check(Log.Dump(), 'E;P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;
}
