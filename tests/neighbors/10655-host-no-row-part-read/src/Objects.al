// The shape of corpus PR 2072 OpenFirstRowWhich.al:989 HostNoRow_OpenView_PartFirstRow (host 68779, part 68773) and its
// neighbors: each page below differs from the served pair in one fact the gate reads.

table 79650 "NB HNR Row"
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

codeunit 79651 "NB HNR Log"
{
    SingleInstance = true;

    var
        Text: Text;
        Mode: Integer;

    procedure Add(Entry: Text)
    begin
        Text += Entry + ';';
    end;

    procedure Dump(): Text
    begin
        exit(Text);
    end;

    procedure Clear()
    begin
        Text := '';
    end;

    // 0: FindFirst (the cell); 1: no find, Rec stays on R3; 2: SetAscending("No.", false), then FindFirst.
    procedure SetMode(NewMode: Integer)
    begin
        Mode := NewMode;
    end;

    procedure Fill(var Row: Record "NB HNR Row")
    begin
        InsertRow(Row, 'R1');
        InsertRow(Row, 'R2');
        InsertRow(Row, 'R3');
        case Mode of
            1:
                ;
            2:
                begin
                    Row.SetAscending("No.", false);
                    Row.FindFirst();
                end;
            else
                Row.FindFirst();
        end;
    end;

    local procedure InsertRow(var Row: Record "NB HNR Row"; No: Code[10])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := No;
        Row.Insert();
    end;

    procedure Find(var Row: Record "NB HNR Row"; Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Row.Find(Which);
        Add('F:' + Format(Found));
        exit(Found);
    end;

    procedure Next(var Row: Record "NB HNR Row"; Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;
}

// The served part: the cell's ListPart.
page 79652 "NB HNR Part"
{
    PageType = ListPart;
    SourceTable = "NB HNR Row";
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
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HNR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB HNR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB HNR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HNR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// The served host: the cell's Card over a temporary table, no trigger.
page 79653 "NB HNR Card"
{
    PageType = Card;
    SourceTable = "NB HNR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HNR Part") { ApplicationArea = All; }
        }
    }
}

page 79654 "NB HNR Document"
{
    PageType = Document;
    SourceTable = "NB HNR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HNR Part") { ApplicationArea = All; }
        }
    }
}

page 79655 "NB HNR ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB HNR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HNR Part") { ApplicationArea = All; }
        }
    }
}

page 79656 "NB HNR Card Linked"
{
    PageType = Card;
    SourceTable = "NB HNR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HNR Part")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }
}

// Over the stored table, which holds no row.
page 79657 "NB HNR Card Stored"
{
    PageType = Card;
    SourceTable = "NB HNR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HNR Part") { ApplicationArea = All; }
        }
    }
}

page 79658 "NB HNR Card OnOpen"
{
    PageType = Card;
    SourceTable = "NB HNR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HNR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HNR Log";
    begin
        Log.Add('H:Open');
    end;
}

// The part's OnOpenPage inserts nothing.
page 79659 "NB HNR Part Empty"
{
    PageType = ListPart;
    SourceTable = "NB HNR Row";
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
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HNR Log";
    begin
        Log.Add('P:Open');
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HNR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79660 "NB HNR Card Empty Part"
{
    PageType = Card;
    SourceTable = "NB HNR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HNR Part Empty") { ApplicationArea = All; }
        }
    }
}

// The served part with one more trigger, OnAfterGetCurrRecord.
page 79661 "NB HNR Part CurRec"
{
    PageType = ListPart;
    SourceTable = "NB HNR Row";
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
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HNR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HNR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB HNR Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 79662 "NB HNR Card CurRec Part"
{
    PageType = Card;
    SourceTable = "NB HNR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HNR Part CurRec") { ApplicationArea = All; }
        }
    }
}

page 79663 "NB HNR Card RO Part"
{
    PageType = Card;
    SourceTable = "NB HNR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HNR Part")
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }
}

// The part over the stored table, which the test fills; its OnOpenPage only finds the first row.
page 79664 "NB HNR Part Stored"
{
    PageType = ListPart;
    SourceTable = "NB HNR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HNR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79665 "NB HNR Card Stored Part"
{
    PageType = Card;
    SourceTable = "NB HNR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HNR Part Stored") { ApplicationArea = All; }
        }
    }
}

// The part fills itself in OnOpenPage and declares no other trigger.
page 79666 "NB HNR Part Open Only"
{
    PageType = ListPart;
    SourceTable = "NB HNR Row";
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
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HNR Log";
    begin
        Log.Fill(Rec);
    end;
}

page 79667 "NB HNR Card Open Only Part"
{
    PageType = Card;
    SourceTable = "NB HNR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HNR Part Open Only") { ApplicationArea = All; }
        }
    }
}
