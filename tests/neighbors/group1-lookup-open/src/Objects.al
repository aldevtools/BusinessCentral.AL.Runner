table 50100 "FGP Hdr"
{
    LookupPageId = "FGP List";

    fields
    {
        field(1; "Doc Type"; Option) { OptionMembers = Quote,Order; }
        field(2; "No."; Code[20])
        {
            trigger OnValidate()
            var
                Log: Codeunit "FGP Log";
            begin
                Log.Add('T.VNo(' + "No." + ',x=' + xRec."No." + ')');
            end;
        }
    }
    keys { key(PK; "Doc Type", "No.") { Clustered = true; } }
}

table 50101 "FGP Other"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Kind; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50100 "FGP Log"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Start()
    begin
        Lines := '';
    end;

    procedure Value(): Text
    begin
        exit(Lines);
    end;

    procedure Rec(Hdr: Record "FGP Hdr"): Text
    begin
        exit(StrSubstNo('%1/%2', Hdr."Doc Type", Hdr."No."));
    end;
}

page 50100 "FGP List"
{
    PageType = List;
    SourceTable = "FGP Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(Rows) {
        field("Doc Type"; Rec."Doc Type") { ApplicationArea = All; }
        field("No."; Rec."No.") { ApplicationArea = All; }
    } } }

    trigger OnOpenPage()
    begin
        Log.Add('Open(' + Log.Rec(Rec) + ')');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Log.Rec(Rec) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Log.Rec(Rec) + ')');
    end;

    trigger OnClosePage()
    begin
        Log.Add('Close(' + Log.Rec(Rec) + ')');
    end;

    var
        Log: Codeunit "FGP Log";
}

page 50101 "FGP List Ed"
{
    PageType = List;
    SourceTable = "FGP Hdr";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(Rows) {
        field("Doc Type"; Rec."Doc Type") { ApplicationArea = All; }
        field("No."; Rec."No.") { ApplicationArea = All; }
    } } }

    trigger OnOpenPage()
    begin
        Log.Add('Open(' + Log.Rec(Rec) + ')');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Log.Rec(Rec) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Log.Rec(Rec) + ')');
    end;

    trigger OnClosePage()
    begin
        Log.Add('Close(' + Log.Rec(Rec) + ')');
    end;

    var
        Log: Codeunit "FGP Log";
}

page 50102 "FGP List NoIns"
{
    PageType = List;
    SourceTable = "FGP Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;

    layout { area(Content) { repeater(Rows) {
        field("Doc Type"; Rec."Doc Type") { ApplicationArea = All; }
        field("No."; Rec."No.") { ApplicationArea = All; }
    } } }

    trigger OnOpenPage()
    begin
        Log.Add('Open(' + Log.Rec(Rec) + ')');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Log.Rec(Rec) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Log.Rec(Rec) + ')');
    end;

    trigger OnClosePage()
    begin
        Log.Add('Close(' + Log.Rec(Rec) + ')');
    end;

    var
        Log: Codeunit "FGP Log";
}

page 50103 "FGP Card"
{
    PageType = Card;
    SourceTable = "FGP Hdr";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) {
        field("Doc Type"; Rec."Doc Type") { ApplicationArea = All; }
        field("No."; Rec."No.") { ApplicationArea = All; }
    } } }

    trigger OnOpenPage()
    begin
        Log.Add('Open(' + Log.Rec(Rec) + ')');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Log.Rec(Rec) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Log.Rec(Rec) + ')');
    end;

    trigger OnClosePage()
    begin
        Log.Add('Close(' + Log.Rec(Rec) + ')');
    end;

    var
        Log: Codeunit "FGP Log";
}

page 50104 "FGP Worksheet"
{
    PageType = Worksheet;
    SourceTable = "FGP Hdr";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(Rows) {
        field("Doc Type"; Rec."Doc Type") { ApplicationArea = All; }
        field("No."; Rec."No.") { ApplicationArea = All; }
    } } }

    trigger OnOpenPage()
    begin
        Log.Add('Open(' + Log.Rec(Rec) + ')');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Log.Rec(Rec) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Log.Rec(Rec) + ')');
    end;

    trigger OnClosePage()
    begin
        Log.Add('Close(' + Log.Rec(Rec) + ')');
    end;

    var
        Log: Codeunit "FGP Log";
}

page 50105 "FGP List Temp"
{
    PageType = List;
    SourceTable = "FGP Hdr";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(Rows) {
        field("Doc Type"; Rec."Doc Type") { ApplicationArea = All; }
        field("No."; Rec."No.") { ApplicationArea = All; }
    } } }

    trigger OnOpenPage()
    begin
        Log.Add('Open(' + Log.Rec(Rec) + ')');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Log.Rec(Rec) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Log.Rec(Rec) + ')');
    end;

    trigger OnClosePage()
    begin
        Log.Add('Close(' + Log.Rec(Rec) + ')');
    end;

    var
        Log: Codeunit "FGP Log";
}
