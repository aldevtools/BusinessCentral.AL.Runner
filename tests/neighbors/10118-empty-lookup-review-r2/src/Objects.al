// Review round 2 of PR 10144 (al-runner issue 10118): GetRecord and the caller's record after closes of a lookup List over
// an empty view other than the test's Cancel (corpus PR 1882 at db4db9015, *CloseKinds.al), each next to a close or a page
// that keeps main's answer.

table 79640 "NR ELK2 Hdr"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NR ELK2 List";
    fields
    {
        field(1; "Doc Type"; Option)
        {
            OptionMembers = Quote,"Order";
            DataClassification = SystemMetadata;
        }
        field(3; "No."; Code[20])
        {
            DataClassification = SystemMetadata;
            trigger OnValidate()
            begin
                Descr := 'V-' + "No.";
            end;
        }
        field(4; "Group Code"; Code[20]) { DataClassification = SystemMetadata; }
        field(5; Descr; Text[30]) { DataClassification = SystemMetadata; }
        field(6; Note; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Doc Type", "No.") { Clustered = true; }
    }
}

// The probe's List: Editable = false, OnNewRecord writes Note.
page 79640 "NR ELK2 List"
{
    PageType = List;
    SourceTable = "NR ELK2 Hdr";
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
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Note := 'N-' + Rec."No.";
    end;
}

// The same List with an action that closes the page from its own code.
page 79641 "NR ELK2 Close List"
{
    PageType = List;
    SourceTable = "NR ELK2 Hdr";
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
    actions
    {
        area(Processing)
        {
            action(CloseIt)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Note := 'N-' + Rec."No.";
    end;
}

// An editable List: another served cell of corpus PR 1873, not the List of 1882.
page 79642 "NR ELK2 Ed List"
{
    PageType = List;
    SourceTable = "NR ELK2 Hdr";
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
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Note := 'N-' + Rec."No.";
    end;
}

// A SourceTableTemporary List: another served cell of corpus PR 1873, not the List of 1882.
page 79643 "NR ELK2 Temp List"
{
    PageType = List;
    SourceTable = "NR ELK2 Hdr";
    SourceTableTemporary = true;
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
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Note := 'N-' + Rec."No.";
    end;
}
