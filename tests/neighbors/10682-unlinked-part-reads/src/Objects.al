// The objects of corpus PR 2107 tests/al-language/pages/onopenpage-moves-rec/NoRowHostNeighbors.al (master 330f396),
// renamed (68787..68798 as 80600..80611), then variants that flip one fact each.

table 80600 "NB NRH Row"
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

codeunit 80601 "NB NRH Log"
{
    SingleInstance = true;

    var
        Entries: Text;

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

    procedure Take() Taken: Text
    begin
        Taken := Entries;
        Entries := '';
    end;

    procedure InsertRows(var Row: Record "NB NRH Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB NRH Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
    end;

    procedure Find(var Row: Record "NB NRH Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB NRH Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

// The part over a temporary table that fills itself in its OnOpenPage (as "LT OFR Part" in mode FirstRow).
page 80602 "NB NRH Part"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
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
        Log: Codeunit "NB NRH Log";
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NRH Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NRH Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NRH Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// A Document host with no row and no trigger.
page 80603 "NB NRH Doc Host No Row"
{
    PageType = Document;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host with no row and no trigger.
page 80604 "NB NRH ListPlus Host No Row"
{
    PageType = ListPlus;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Part") { ApplicationArea = All; }
        }
    }
}

// A Card host with no row and no trigger (as "LT OFR Host No Row").
page 80605 "NB NRH Card Host No Row"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Part") { ApplicationArea = All; }
        }
    }
}

// The part over the normal table: the test inserts the rows.
page 80606 "NB NRH Stored Part"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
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

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NRH Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NRH Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NRH Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB NRH Log";
    begin
        Log.Add('W');
    end;
}

// A Card host with no row and no trigger, over the part of the normal table.
page 80607 "NB NRH Card Host Stored"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Stored Part") { ApplicationArea = All; }
        }
    }
}

// The stored part on a Document host with no row and no trigger: corpus PR 2179 measures the stored part on the Card host
// only (NoRowHostCalls.al:2399), and that the host does not decide the read of its self-filled part (:1887 - :2374).
page 80650 "NB NRH Doc Host Stored"
{
    PageType = Document;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Stored Part") { ApplicationArea = All; }
        }
    }
}

// A Card host with no row whose only trigger is an empty OnOpenPage.
page 80608 "NB NRH Card Host Open"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
    end;
}

// A Document host with a row.
page 80609 "NB NRH Doc Host Row"
{
    PageType = Document;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// A ListPlus host with a row.
page 80610 "NB NRH ListPlus Host Row"
{
    PageType = ListPlus;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// A Card host with a row, over the part of the normal table.
page 80611 "NB NRH Card Host Stored Row"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Stored Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// A Document host with no row whose only trigger is an empty OnOpenPage (measured with this log on a Card host only).
page 80612 "NB NRH Doc Host Open"
{
    PageType = Document;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
    end;
}

// The self-filled part whose OnOpenPage does not call Rec.FindFirst().
page 80613 "NB NRH Part NoFindFirst"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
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
        Log: Codeunit "NB NRH Log";
    begin
        Log.InsertRows(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NRH Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NRH Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NRH Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 80614 "NB NRH Card Host NoFindFirst"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Part NoFindFirst") { ApplicationArea = All; }
        }
    }
}

// The stored part without OnNewRecord.
page 80615 "NB NRH Stored Part NoNew"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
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

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NRH Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NRH Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NRH Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

}

page 80616 "NB NRH Card Host NoNew"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Stored Part NoNew") { ApplicationArea = All; }
        }
    }
}

// A Card host with no row whose stored part is linked to its key.
page 80617 "NB NRH Card Host Linked"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Stored Part") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }
}

// The self-filled part with an OnAfterGetCurrRecord that logs.
page 80618 "NB NRH Part CurrRec"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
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
        Log: Codeunit "NB NRH Log";
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NRH Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NRH Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NRH Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB NRH Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 80619 "NB NRH Doc Host Row CurrRec"
{
    PageType = Document;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Part CurrRec") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// The log with one more procedure.
codeunit 80620 "NB NRH Log Plus"
{
    SingleInstance = true;

    var
        Entries: Text;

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

    procedure Take() Taken: Text
    begin
        Taken := Entries;
        Entries := '';
    end;

    procedure InsertRows(var Row: Record "NB NRH Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB NRH Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
    end;

    procedure Find(var Row: Record "NB NRH Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB NRH Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;

    procedure Count(): Integer
    begin
        exit(StrLen(Entries));
    end;
}

page 80621 "NB NRH Part LogPlus"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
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
        Log: Codeunit "NB NRH Log Plus";
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NRH Log Plus";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NRH Log Plus";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NRH Log Plus";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 80622 "NB NRH Card Host LogPlus"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRH Part LogPlus") { ApplicationArea = All; }
        }
    }
}

// Objects of corpus PR 2151 tests/al-language/pages/onopenpage-moves-rec/NoRowHostNeighborsMore.al (0b30e9ca), renamed (log
// 68582 as 80631, parts and hosts 80632..80643), each part and its first-open host used by one test only.

codeunit 80631 "NB NRX Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Clear()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Taken: Text
    begin
        Taken := Entries;
        Entries := '';
    end;

    procedure InsertRows(var Row: Record "NB NRH Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    procedure InsertOne(var Row: Record "NB NRH Row")
    begin
        Insert(Row, 'R1', 'alpha');
    end;

    procedure InsertSixty(var Row: Record "NB NRH Row")
    var
        i: Integer;
    begin
        for i := 1 to 60 do
            Insert(Row, 'R' + Format(i, 0, '<Integer,2><Filler Character,0>'), 'n' + Format(i));
    end;

    local procedure Insert(var Row: Record "NB NRH Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
    end;

    procedure Find(var Row: Record "NB NRH Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB NRH Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

page 80632 "NB NRX Part"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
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
        Log: Codeunit "NB NRX Log";
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NRX Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NRX Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NRX Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 80633 "NB NRX Card Host No Row"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRX Part") { ApplicationArea = All; }
        }
    }
}

page 80634 "NB NRX Part First"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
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
        Log: Codeunit "NB NRX Log";
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NRX Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NRX Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NRX Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 80635 "NB NRX Card Host First"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRX Part First") { ApplicationArea = All; }
        }
    }
}

page 80636 "NB NRX Part Shared"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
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
        Log: Codeunit "NB NRX Log";
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NRX Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NRX Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NRX Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 80637 "NB NRX Card Host Shared A"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRX Part Shared") { ApplicationArea = All; }
        }
    }
}

page 80638 "NB NRX Card Host Shared B"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRX Part Shared") { ApplicationArea = All; }
        }
    }
}

page 80639 "NB NRX Doc Host No Row"
{
    PageType = Document;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRX Part") { ApplicationArea = All; }
        }
    }
}

page 80640 "NB NRX Stored Part"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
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

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NRX Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NRX Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NRX Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB NRX Log";
    begin
        Log.Add('W');
    end;
}

page 80641 "NB NRX Card Host Stored"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRX Stored Part") { ApplicationArea = All; }
        }
    }
}

page 80642 "NB NRX Cur Part"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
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
        Log: Codeunit "NB NRX Log";
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NRX Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NRX Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NRX Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB NRX Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 80643 "NB NRX Doc Host Cur No Row"
{
    PageType = Document;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRX Cur Part") { ApplicationArea = All; }
        }
    }
}
