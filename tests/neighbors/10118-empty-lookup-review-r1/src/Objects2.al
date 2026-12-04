// Review round 1, part 3: the SourceTableTemporary and lookup Worksheet cells of corpus PR 1873, the silent lookup open of
// Y68LookupGetRecord.al, the SetFilter equal-ends rule, each next to the shapes that keep main's answer.

page 79605 "NR ELK Temp List"
{
    PageType = List;
    SourceTable = "NR ELK Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Rec."No." + ')');
    end;

    var
        Log: Codeunit "NR ELK Log";
}

// The table of Y68LookupGetRecord.al:383: no field trigger, so the open of its lookup runs no AL code.
table 79602 "NR ELK Plain"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Doc Type"; Option) { OptionMembers = Quote,"Order"; DataClassification = SystemMetadata; }
        field(3; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(5; Descr; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Doc Type", "No.") { Clustered = true; }
    }
}

// The page of Y68LookupGetRecord.al:383: Editable = false, OnOpenPage its only code.
page 79606 "NR ELK Quiet List"
{
    PageType = List;
    SourceTable = "NR ELK Plain";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
    end;
}

// The same page with an OnClosePage trigger.
page 79607 "NR ELK Quiet Close List"
{
    PageType = List;
    SourceTable = "NR ELK Plain";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
    end;

    trigger OnClosePage()
    begin
    end;
}

// The same page with a subscriber to its events.
page 79608 "NR ELK Quiet Sub List"
{
    PageType = List;
    SourceTable = "NR ELK Plain";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
    end;
}

// The same page, editable.
page 79609 "NR ELK Quiet Ed List"
{
    PageType = List;
    SourceTable = "NR ELK Plain";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
    end;
}

codeunit 79607 "NR ELK Quiet Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"NR ELK Quiet Sub List", 'OnAfterValidateEvent', 'No.', false, false)]
    local procedure OnAfterValidateNo(var Rec: Record "NR ELK Plain")
    begin
    end;
}
