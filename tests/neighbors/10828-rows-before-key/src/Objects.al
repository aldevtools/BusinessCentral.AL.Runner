table 79800 "NRB Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "NRB Log"; begin Log.Add('H.OnInsert:' + Show()); end;
    trigger OnModify() var Log: Codeunit "NRB Log"; begin Log.Add('H.OnModify:' + Show()); end;
    procedure Show(): Text begin exit("No." + '/' + Name); end;
}

table 79801 "NRB Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } }
}

table 79802 "NRB Trig Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } }
    trigger OnInsert() begin end;
}

codeunit 79800 "NRB Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit('[' + R + ']'); end;
}

page 79800 "NRB Lines"
{
    PageType = ListPart; SourceTable = "NRB Line"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows) { field("Line No."; Rec."Line No.") { ApplicationArea = All; } }
        }
    }
}

page 79801 "NRB Trig Lines"
{
    PageType = ListPart; SourceTable = "NRB Trig Line"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows) { field("Line No."; Rec."Line No.") { ApplicationArea = All; } }
        }
    }
}

page 79802 "NRB Card"
{
    PageType = Card; SourceTable = "NRB Host"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NRB Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 79803 "NRB ListPlus"
{
    PageType = ListPlus; SourceTable = "NRB Host"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NRB Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 79804 "NRB Document"
{
    PageType = Document; SourceTable = "NRB Host"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NRB Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 79805 "NRB FactBox Card"
{
    PageType = Card; SourceTable = "NRB Host"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NRB Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 79806 "NRB Trig Card"
{
    PageType = Card; SourceTable = "NRB Host"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NRB Trig Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}
