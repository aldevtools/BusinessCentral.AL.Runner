// The reporter's repro of al-runner issue 9695: its table is the one of 9694, its pages renumbered 50110-50116.
// Description's Editable divides by a page variable that is 0.
page 50110 "Repro Editable Div Zero"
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
                Editable = (Rec."Entry No." div Zero) >= 0;
            }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }

    var
        Zero: Integer;
}

// Description's Editable divides by a page variable that is 1: true for every row.
page 50111 "Repro Editable Div One"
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
                Editable = (Rec."Entry No." div One) >= 0;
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

// Description's Editable adds a page variable that is 1: true for every row.
page 50112 "Repro Editable Plus One"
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
                Editable = (Rec."Entry No." + One) >= 0;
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

// Description's Editable uses / by a page variable that is 0.
page 50113 "Repro Editable Slash Zero"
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
                Editable = (Rec."Entry No." / Zero) >= 0;
            }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }

    var
        Zero: Integer;
}

// Description's Enabled divides by a page variable that is 0.
page 50114 "Repro Enabled Div Zero"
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
                Enabled = (Rec."Entry No." div Zero) >= 0;
            }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }

    var
        Zero: Integer;
}

// Description's Enabled adds a page variable that is 1: true for every row.
page 50115 "Repro Enabled Plus One"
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
                Enabled = (Rec."Entry No." + One) >= 0;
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

// Description's Editable compares a field with a page variable, without arithmetic: true for every row.
page 50116 "Repro Editable Plain"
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
                Editable = Rec."Entry No." >= Zero;
            }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }

    var
        Zero: Integer;
}
