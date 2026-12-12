// Neighbors of corpus PR 2072 OpenFirstRowWhich.al:989 HostNoRow_OpenView_PartFirstRow. Pages 79652 and 79653, table 79650

// and codeunit 79651 are the cell's host 68779, part 68773, table 68770 and log 68771, renamed (bodies unchanged). Every

// other object differs from them in one fact the gate reads.



table 79650 "NB OFR Row"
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

codeunit 79651 "NB OFR Log"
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

    procedure Fill(var Row: Record "NB OFR Row")
    var
        Buffer: Record "NB OFR Row" temporary;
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

    procedure Position(var Row: Record "NB OFR Row")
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

    procedure InsertRows(var Row: Record "NB OFR Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB OFR Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
        if No = 'R1' then
            FirstRowId := Row.SystemId;
    end;

    procedure Find(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB OFR Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

page 79652 "NB OFR Part"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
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
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure UpdateNoSave()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('P:Update');
        CurrPage.Update(false);
    end;
}

page 79653 "NB OFR Host No Row"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }
}

page 79654 "NB OFR Doc No Row"
{
    PageType = Document;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }
}

page 79655 "NB OFR ListPlus No Row"
{
    PageType = ListPlus;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }
}

page 79656 "NB OFR Host Linked"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }
}

page 79657 "NB OFR Host OnOpen"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('H');
    end;
}

page 79658 "NB OFR Host RO Part"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; Editable = false; }
        }
    }
}

page 79659 "NB OFR Part FindFalse"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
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
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Find(Rec, Which);
        exit(false);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure UpdateNoSave()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('P:Update');
        CurrPage.Update(false);
    end;
}

page 79660 "NB OFR Host FindFalse"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part FindFalse") { ApplicationArea = All; }
        }
    }
}

page 79661 "NB OFR Part NextZero"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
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
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Next(Rec, Steps);
        exit(0);
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure UpdateNoSave()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('P:Update');
        CurrPage.Update(false);
    end;
}

page 79662 "NB OFR Host NextZero"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part NextZero") { ApplicationArea = All; }
        }
    }
}

page 79663 "NB OFR Part AgrWrites"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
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
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
        Rec.Name := 'x';
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure UpdateNoSave()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('P:Update');
        CurrPage.Update(false);
    end;
}

page 79664 "NB OFR Host AgrWrites"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part AgrWrites") { ApplicationArea = All; }
        }
    }
}

table 79665 "NB OFR Row Trig"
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

    trigger OnInsert()
    begin
        Name := Name;
    end;
}

codeunit 79666 "NB OFR Log Trig"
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

    procedure Fill(var Row: Record "NB OFR Row Trig")
    var
        Buffer: Record "NB OFR Row Trig" temporary;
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

    procedure Position(var Row: Record "NB OFR Row Trig")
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

    procedure InsertRows(var Row: Record "NB OFR Row Trig")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB OFR Row Trig"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
        if No = 'R1' then
            FirstRowId := Row.SystemId;
    end;

    procedure Find(var Row: Record "NB OFR Row Trig"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB OFR Row Trig"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

page 79667 "NB OFR Part Trig"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row Trig";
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
        Log: Codeunit "NB OFR Log Trig";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log Trig";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log Trig";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log Trig";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB OFR Log Trig";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure UpdateNoSave()
    var
        Log: Codeunit "NB OFR Log Trig";
    begin
        Log.Add('P:Update');
        CurrPage.Update(false);
    end;
}

page 79668 "NB OFR Host Trig"
{
    PageType = Card;
    SourceTable = "NB OFR Row Trig";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part Trig") { ApplicationArea = All; }
        }
    }
}

// The cell's log without SingleInstance: the test's log and each trigger's log are separate instances.
codeunit 79671 "NB OFR Log NoSI"
{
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

    procedure Fill(var Row: Record "NB OFR Row")
    var
        Buffer: Record "NB OFR Row" temporary;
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

    procedure Position(var Row: Record "NB OFR Row")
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

    procedure InsertRows(var Row: Record "NB OFR Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB OFR Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
        if No = 'R1' then
            FirstRowId := Row.SystemId;
    end;

    procedure Find(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB OFR Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

page 79672 "NB OFR Part NoSI"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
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
        Log: Codeunit "NB OFR Log NoSI";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log NoSI";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log NoSI";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log NoSI";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB OFR Log NoSI";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure UpdateNoSave()
    var
        Log: Codeunit "NB OFR Log NoSI";
    begin
        Log.Add('P:Update');
        CurrPage.Update(false);
    end;
}

page 79673 "NB OFR Host NoSI"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part NoSI") { ApplicationArea = All; }
        }
    }
}

// The cell's log whose Fill declares its Row parameter temporary: the same bodies under another signature.
codeunit 79674 "NB OFR Log TempParam"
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

    procedure Fill(var Row: Record "NB OFR Row" temporary)
    var
        Buffer: Record "NB OFR Row" temporary;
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

    procedure Position(var Row: Record "NB OFR Row")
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

    procedure InsertRows(var Row: Record "NB OFR Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB OFR Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
        if No = 'R1' then
            FirstRowId := Row.SystemId;
    end;

    procedure Find(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB OFR Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

page 79675 "NB OFR Part TempParam"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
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
        Log: Codeunit "NB OFR Log TempParam";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log TempParam";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log TempParam";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log TempParam";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB OFR Log TempParam";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure UpdateNoSave()
    var
        Log: Codeunit "NB OFR Log TempParam";
    begin
        Log.Add('P:Update');
        CurrPage.Update(false);
    end;
}

page 79676 "NB OFR Host TempParam"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part TempParam") { ApplicationArea = All; }
        }
    }
}

// The cell's part with one more procedure, which no trigger calls.
page 79677 "NB OFR Part Extra"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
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
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure UpdateNoSave()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('P:Update');
        CurrPage.Update(false);
    end;

    procedure Extra(): Integer
    begin
        exit(1);
    end;
}

page 79678 "NB OFR Host Extra"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part Extra") { ApplicationArea = All; }
        }
    }
}

page 79680 "NB OFR Card Open Empty"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
    end;
}

page 79681 "NB OFR Doc Open Empty"
{
    PageType = Document;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
    end;
}

page 79682 "NB OFR ListPlus Open Empty"
{
    PageType = ListPlus;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
    end;
}
