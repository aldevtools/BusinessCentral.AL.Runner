// Neighbors of the two rules of pages/open/static_lookup_row.rs (corpus 600cb7324e, EmptyLookupValidate.al): a statically
// opened lookup List stands on one row and Cancel reads it again; a temporary List handed a stored record shows its row.

table 79700 "NS Hdr"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NS List";
    fields
    {
        field(1; "Doc Type"; Option)
        {
            OptionMembers = Quote,"Order";
            DataClassification = SystemMetadata;
        }
        field(3; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(4; "Group Code"; Code[20]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Doc Type", "No.") { Clustered = true; }
    }
}

codeunit 79700 "NS Log"
{
    SingleInstance = true;

    var
        Text: Text;

    procedure Reset()
    begin
        Text := '';
    end;

    procedure Add(Line: Text)
    begin
        if Text <> '' then
            Text += ';';
        Text += Line;
    end;

    procedure Value(): Text
    begin
        exit(Text);
    end;
}

// The corpus List: Editable = false.
page 79700 "NS List"
{
    PageType = List;
    SourceTable = "NS Hdr";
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
    var
        Log: Codeunit "NS Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    trigger OnClosePage()
    begin
        Log.Add('Close');
    end;
}

// The corpus temporary List.
page 79701 "NS List Temp"
{
    PageType = List;
    SourceTable = "NS Hdr";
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
    var
        Log: Codeunit "NS Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    trigger OnClosePage()
    begin
        Log.Add('Close');
    end;
}

// An editable List.
page 79702 "NS List Ed"
{
    PageType = List;
    SourceTable = "NS Hdr";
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
    var
        Log: Codeunit "NS Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    trigger OnClosePage()
    begin
        Log.Add('Close');
    end;
}

// A List with OnFindRecord.
page 79703 "NS List Find"
{
    PageType = List;
    SourceTable = "NS Hdr";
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
    var
        Log: Codeunit "NS Log";

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('Find');
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    trigger OnClosePage()
    begin
        Log.Add('Close');
    end;
}

// A Card over a temporary table.
page 79704 "NS Card Temp"
{
    PageType = Card;
    SourceTable = "NS Hdr";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }
    var
        Log: Codeunit "NS Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    trigger OnClosePage()
    begin
        Log.Add('Close');
    end;
}
