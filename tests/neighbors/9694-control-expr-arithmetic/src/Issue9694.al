// The reporter's repro of al-runner issue 9694, unchanged.
table 50100 "Repro Entry"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Description; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

// Description's Visible divides by a page variable that is 0.
page 50100 "Repro Entry Div Zero"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
            field(Description; Rec.Description)
            {
                ApplicationArea = All;
                Visible = (Rec."Entry No." div Zero) >= 0;
            }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }

    var
        Zero: Integer;
}

// Description's Visible uses / by a page variable that is 0.
page 50101 "Repro Entry Slash Zero"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
            field(Description; Rec.Description)
            {
                ApplicationArea = All;
                Visible = (Rec."Entry No." / Zero) >= 0;
            }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }

    var
        Zero: Integer;
}

// Description's Visible divides by a page variable that is 1: false for every row.
page 50102 "Repro Entry Div One"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
            field(Description; Rec.Description)
            {
                ApplicationArea = All;
                Visible = (Rec."Entry No." div One) < 0;
            }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    var
        One: Integer;
}

// Description's Visible adds a page variable that is 1: false for every row.
page 50103 "Repro Entry Plus One"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
            field(Description; Rec.Description)
            {
                ApplicationArea = All;
                Visible = (Rec."Entry No." + One) < 0;
            }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    var
        One: Integer;
}

// Description's Visible multiplies by a page variable that is 1: false for every row.
page 50104 "Repro Entry Times One"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
            field(Description; Rec.Description)
            {
                ApplicationArea = All;
                Visible = (Rec."Entry No." * One) < 0;
            }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    var
        One: Integer;
}

// Description's Visible compares a field with a page variable, without arithmetic: false for every row.
page 50105 "Repro Entry Plain"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
            field(Description; Rec.Description)
            {
                ApplicationArea = All;
                Visible = Rec."Entry No." < Zero;
            }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }

    var
        Zero: Integer;
}

// A List page: the repeater's Description Visible divides by a page variable that is 0.
page 50106 "Repro Entry List Div Zero"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Visible = (Rec."Entry No." div Zero) >= 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    var
        Zero: Integer;
}

// A List page: the repeater's Description Visible divides by a page variable that is 1: true for every row.
page 50107 "Repro Entry List Div One"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Visible = (Rec."Entry No." div One) >= 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    var
        One: Integer;
}

codeunit 50100 "Repro Entry Opener"
{
    procedure Open(EntryNo: Integer)
    var
        Entry: Record "Repro Entry";
    begin
        Entry.SetRange("Entry No.", EntryNo);
        Page.RunModal(Page::"Repro Entry Div Zero", Entry);
    end;
}
