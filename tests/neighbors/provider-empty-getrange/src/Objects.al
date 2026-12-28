table 78620 "NPR Header"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 78621 "NPR Line"
{
    fields { field(1; "Header No."; Code[20]) { } field(2; "Line No."; Integer) { } }
    keys { key(PK; "Header No.", "Line No.") { Clustered = true; } }
}

table 78622 "NPR Detail"
{
    fields { field(1; "Header No."; Code[20]) { } field(2; "Line No."; Integer) { } field(3; Seq; Integer) { } }
    keys { key(PK; "Header No.", "Line No.", Seq) { Clustered = true; } }
}

codeunit 78620 "NPR Log"
{
    SingleInstance = true;

    var
        Lines: TextBuilder;

    procedure Reset() begin Clear(Lines); end;

    procedure Step(T: Text) begin Lines.Append(T + ' '); end;

    procedure Dump(): Text begin exit(Lines.ToText()); end;
}

page 78620 "NPR Lines"
{
    PageType = ListPart;
    SourceTable = "NPR Line";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field("Line No."; Rec."Line No.") { ApplicationArea = All; } } } }
}

// Reads the link filter, as the reporter's page does.
page 78621 "NPR Reads Filter"
{
    PageType = ListPart;
    SourceTable = "NPR Detail";
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) { field(Seq; Rec.Seq) { ApplicationArea = All; } } } }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NPR Log";
    begin
        if Rec.HasFilter() then
            Log.Step('curr:' + Format(Rec.GetRangeMax("Line No.")))
        else
            Log.Step('curr:nofilter');
    end;
}

// A row trigger that never reads a filter.
page 78622 "NPR Blind"
{
    PageType = ListPart;
    SourceTable = "NPR Detail";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(Seq; Rec.Seq) { ApplicationArea = All; } } } }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('curr:' + Format(Rec.Seq));
    end;
}

page 78623 "NPR No Triggers"
{
    PageType = ListPart;
    SourceTable = "NPR Detail";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(Seq; Rec.Seq) { ApplicationArea = All; } } } }
}

// Not served: the part has an action.
page 78624 "NPR With Action"
{
    PageType = ListPart;
    SourceTable = "NPR Detail";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(Seq; Rec.Seq) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Nothing) { ApplicationArea = All; trigger OnAction() begin end; } } }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('curr:' + Rec.GetFilter("Line No."));
    end;
}

// Not served: the part has a control trigger.
page 78625 "NPR Field Trigger"
{
    PageType = ListPart;
    SourceTable = "NPR Detail";
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Seq; Rec.Seq) { ApplicationArea = All; trigger OnDrillDown() begin end; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('curr:' + Rec.GetFilter("Line No."));
    end;
}

// Not served: an editable ListPart.
page 78626 "NPR Editable"
{
    PageType = ListPart;
    SourceTable = "NPR Detail";
    layout { area(Content) { repeater(Rows) { field(Seq; Rec.Seq) { ApplicationArea = All; } } } }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('curr:' + Rec.GetFilter("Line No."));
    end;
}

// Served: two of the three Allowed properties are false (the pairs are measured).
page 78627 "NPR Two Allowed"
{
    PageType = ListPart;
    SourceTable = "NPR Detail";
    InsertAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) { field(Seq; Rec.Seq) { ApplicationArea = All; } } } }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('curr:' + Rec.GetFilter("Line No."));
    end;
}

page 78630 "NPR Card Reads"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Reads Filter") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}

page 78631 "NPR Card Blind"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Blind") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}

page 78632 "NPR Card None"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR No Triggers") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}

page 78633 "NPR Card Action"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR With Action") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}

page 78634 "NPR Card Field Trigger"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Field Trigger") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}

page 78635 "NPR Card Editable"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Editable") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}

page 78636 "NPR Card Two Allowed"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Two Allowed") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}

// Not served: another kind of host.
page 78637 "NPR ListPlus Host"
{
    PageType = ListPlus;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Reads Filter") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}

// Not served: a page extension adds the Provider's dependent part.
page 78638 "NPR Card Extended"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
        }
    }
}

pageextension 78638 "NPR Card Extension" extends "NPR Card Extended"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(Det; "NPR Reads Filter") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}
