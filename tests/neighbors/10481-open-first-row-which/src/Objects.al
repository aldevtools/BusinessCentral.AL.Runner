// Neighbors of al-runner issue 10481: the Which of an open's first OnFindRecord when OnOpenPage left Rec on the first row.
// The measured shape (corpus PR 2044) is a List or an unlinked ListPart in a plain Card, over a temporary source, unextended,
// with OnOpenPage, OnFindRecord, OnNextRecord and OnAfterGetRecord. Each other page here changes one of those facts.

table 79600 "NB OFR Row"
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
        key(ByName; Name) { }
    }
}

codeunit 79601 "NB OFR Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Mode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName,OneRowNoFind,OneRowFindFirst,ReverseNoFind;

    procedure SetMode(NewMode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName,OneRowNoFind,OneRowFindFirst,ReverseNoFind)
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

    // The first entry of the log: the Which of the open's first OnFindRecord.
    procedure FirstFind(): Text
    begin
        if Entries = '' then
            exit('');
        exit(CopyStr(Entries, 1, StrPos(Entries, ';') - 1));
    end;

    // The modes after FilteredByName fill the rows their own way: one row (Rec on it by Insert, or by FindFirst after it),
    // or R3, R2, R1 inserted in that order (Rec on R1, the first row, by Insert alone).
    procedure Fill(var Row: Record "NB OFR Row")
    begin
        case Mode of
            Mode::OneRowNoFind:
                Insert(Row, 'R1', 'charlie');
            Mode::OneRowFindFirst:
                begin
                    Insert(Row, 'R1', 'charlie');
                    Row.FindFirst();
                end;
            Mode::ReverseNoFind:
                begin
                    Insert(Row, 'R3', 'bravo');
                    Insert(Row, 'R2', 'alpha');
                    Insert(Row, 'R1', 'charlie');
                end;
            else begin
                InsertRows(Row);
                Position(Row);
            end;
        end;
    end;

    procedure InsertRows(var Row: Record "NB OFR Row")
    begin
        Insert(Row, 'R1', 'charlie');
        Insert(Row, 'R2', 'alpha');
        Insert(Row, 'R3', 'bravo');
    end;

    procedure Position(var Row: Record "NB OFR Row")
    begin
        case Mode of
            Mode::FirstRow:
                Row.FindFirst();
            Mode::SecondRow:
                Row.Get('R2');
            Mode::Filtered:
                begin
                    Row.SetRange("No.", 'R2', 'R3');
                    Row.FindFirst();
                end;
            Mode::OtherKey:
                begin
                    Row.SetCurrentKey(Name);
                    Row.FindFirst();
                end;
            Mode::GetFirst:
                Row.Get('R1');
            Mode::FilteredByName:
                begin
                    Row.SetRange(Name, 'alpha', 'bravo');
                    Row.FindFirst();
                end;
        end;
    end;

    local procedure Insert(var Row: Record "NB OFR Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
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

page 79602 "NB OFR List"
{
    PageType = List;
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
}

// The measured List without OnNextRecord.
page 79603 "NB OFR List NoNext"
{
    PageType = List;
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

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// The measured List over a database table: the test inserts the rows.
page 79604 "NB OFR Real List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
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
        Log: Codeunit "NB OFR Log";
    begin
        Log.Position(Rec);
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
}

// The measured List with a page extension.
page 79605 "NB OFR Extended List"
{
    PageType = List;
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
}

pageextension 79606 "NB OFR Extended List Ext" extends "NB OFR Extended List"
{
    layout
    {
        addlast(Rows)
        {
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 79607 "NB OFR Part"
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

    // Called by the hosts' OnAfterGetRecord (79613): Rec onto row No, logged as M:<No>=<found>.
    procedure MoveTo(No: Code[10])
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('M:' + No + '=' + Format(Rec.Get(No)));
    end;

    // Called by the hosts' OnAfterGetRecord (79614), logged as U.
    procedure UpdatePart()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('U');
        CurrPage.Update(false);
    end;
}

page 79608 "NB OFR Card Host"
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
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79609 "NB OFR Doc Host"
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
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79610 "NB OFR Linked Host"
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
            part(Lines; "NB OFR Part") { ApplicationArea = All; SubPageLink = "No." = filter('R1..R3'); }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// The measured Card host without a trigger and without a row.
page 79611 "NB OFR NoRow Host"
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

// The measured Card host with an empty OnAfterGetRecord (corpus PR 2072 HostEmptyAfterGetRecord_OpenView_PartFirstRow).
page 79612 "NB OFR Agr Host"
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
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

// The measured Card host whose OnAfterGetRecord moves the part's Rec to R2.
page 79613 "NB OFR Moving Host"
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
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveTo('R2');
    end;
}

// The measured Card host whose OnAfterGetRecord asks the part's CurrPage.Update(false).
page 79614 "NB OFR Updating Host"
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
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.UpdatePart();
    end;
}
