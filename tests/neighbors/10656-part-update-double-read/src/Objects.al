// Neighbors of al-runner issue 10668 (open item 2, from 10656) (al-vm pages/part_find_again_at_open.rs): copies of the pages and the log codeunit of corpus
// PR 2072 (pages/onopenpage-moves-rec/OpenFirstRowWhich.al: table 68770, codeunit 68771, pages 68773, 68782, 68784) under other
// names, and one page per changed fact: a host with two rows (70655, 70659), a host that also declares OnAfterGetCurrRecord
// (70656), a part whose procedure asks CurrPage.Update(true) (70657, on host 70658).

table 70650 "NB10656 Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// A table of its own with no code, for the test's writes between two reads: the shape of corpus PR 2157 table 68772 "LT OFR
// Other Wide" and of the hosts' own table.
table 70690 "NB10656 Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// Tables of the test's writes of corpus PR 2157's round-5 cells (68774 AutoIncrement key, 68775 FlowField), and a table
// whose OnInsert writes another table, a trigger no cell measures.
table 70694 "NB10656 Other AutoInc"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 70695 "NB10656 Other Flow"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Others; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB10656 Other Key");
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 70696 "NB10656 Other Trigger"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Other: Record "NB10656 Other";
    begin
        Other.Init();
        Other."No." := 'T';
        if Other.Insert() then;
    end;
}

// The shape of corpus PR 2157 table 68771 "LT OFR Other" (its key field only): the table the FlowField of 70695 counts, as
// 68775 counts 68771, and the table of the round-6 DeleteAll and RecordRef Modify of 68771.
table 70697 "NB10656 Other Key"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// The shape of 70690 but for NotBlank on Name: a field property no cell measures.
table 70698 "NB10656 Other Props"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { NotBlank = true; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// A table of the two-field shape whose Name declares NotBlank = false, a value no cell measures (corpus PR 2191 68776 has
// NotBlank = true).
table 70700 "NB10656 Other Props False"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { NotBlank = false; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 70651 "NB10656 Log"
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

page 70652 "NB10656 Part"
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

page 70653 "NB10656 Host Update"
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

page 70654 "NB10656 Host Field"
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
            field(PartUpdate; AskPartUpdate()) { ApplicationArea = All; Caption = 'Part Update'; }
            part(Lines; "NB10656 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    local procedure AskPartUpdate(): Text
    begin
        CurrPage.Lines.Page.UpdateNoSave();
        exit('U');
    end;
}

page 70655 "NB10656 Host Two Rows"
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
        Rec."No." := 'H1';
        Rec.Insert();
        Rec.Init();
        Rec."No." := 'H2';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.UpdateNoSave();
    end;
}

page 70656 "NB10656 Host Curr"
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

    trigger OnAfterGetCurrRecord()
    begin
    end

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.UpdateNoSave();
    end;
}

page 70657 "NB10656 Part Save"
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
        CurrPage.Update(true);
    end;
}

page 70658 "NB10656 Host Save"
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
            part(Lines; "NB10656 Part Save") { ApplicationArea = All; }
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

page 70659 "NB10656 Host Field Two Rows"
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
            field(PartUpdate; AskPartUpdate()) { ApplicationArea = All; Caption = 'Part Update'; }
            part(Lines; "NB10656 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H1';
        Rec.Insert();
        Rec.Init();
        Rec."No." := 'H2';
        Rec.Insert();
    end;

    local procedure AskPartUpdate(): Text
    begin
        CurrPage.Lines.Page.UpdateNoSave();
        exit('U');
    end;
}

// The cells' shape with a log that declares `Entries: Text[1000]` instead of `Text`: the same log for these opens, but the log
// codeunit no longer reads as the probe's, so the part is read once, as on main (al-vm part_find_again_at_open.rs `log_is`).
codeunit 70661 "NB10656 Log Wide"
{
    SingleInstance = true;

    var
        Entries: Text[1000];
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
page 70662 "NB10656 Part Wide"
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
        Log: Codeunit "NB10656 Log Wide";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB10656 Log Wide";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB10656 Log Wide";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB10656 Log Wide";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB10656 Log Wide";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure UpdateNoSave()
    var
        Log: Codeunit "NB10656 Log Wide";
    begin
        Log.Add('P:Update');
        CurrPage.Update(false);
    end;
}
page 70663 "NB10656 Host Wide"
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
            part(Lines; "NB10656 Part Wide") { ApplicationArea = All; }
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

// The check of an open's log for every test codeunit of the app. The runner asks the part's first find with `=><` where BC
// asks `=>` (al-runner issue 10481, served by runner PR 10506, not by this change): the first find of the log, found by its
// position (the first `F:`), is read as `=>` when it is `=><`. Every later find is compared as logged.
codeunit 70683 "NB10656 Check"
{
    procedure Open(Have: Text; Want: Text)
    var
        At: Integer;
    begin
        At := StrPos(Have, 'F:');
        if At > 0 then
            if CopyStr(Have, At, 6) = 'F:=><=' then
                Have := CopyStr(Have, 1, At - 1) + 'F:=>=' + CopyStr(Have, At + 6);
        if Have <> Want then
            Error('open log %1, want %2', Have, Want);
    end;
}

// Review round 7 of al-runner PR 10673 (HIGH 1): a FlowField that counts a table of another shape than corpus PR 2157
// table 68771 (key field only), and one that counts its own table. No cell measures either.
table 70704 "NB10656 Flow Of Wide"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Others; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB10656 Other");
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 70705 "NB10656 Flow Of Self"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Others; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB10656 Flow Of Self");
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}
