table 50900 "CPR Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50901 "CPR Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Capacity; Decimal) { }
        field(3; Load; Decimal) { }
    }
    keys { key(PK; "Line No.") { Clustered = true; } }

    procedure FillLines()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec."Line No." := 1; Rec.Capacity := 8; Rec.Insert();
        Rec.FindFirst();
    end;
}

enum 50902 "CPR Period"
{
    value(0; Day) { Caption = 'Day'; }
    value(1; Month) { Caption = 'Month'; }
}

codeunit 50903 "CPR Log"
{
    SingleInstance = true;
    var Entries: Text; PartEntries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
    procedure AddPart(Entry: Text) begin PartEntries += Entry + ';'; end;
    procedure TakePart(): Text var R: Text; begin R := PartEntries; PartEntries := ''; exit(R); end;
}

page 50904 "CPR Lines"
{
    Caption = 'Lines'; DeleteAllowed = false; Editable = false; InsertAllowed = false; LinksAllowed = false;
    PageType = ListPart; SaveValues = true; SourceTable = "CPR Line"; SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field(Capacity; Rec.Capacity) { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage() begin Log.AddPart('lines.OnOpenPage'); Rec.FillLines(); end;
    trigger OnFindRecord(Which: Text): Boolean begin Log.AddPart('lines.OnFindRecord'); exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin Log.AddPart('lines.OnNextRecord'); exit(Rec.Next(Steps)); end;
    trigger OnAfterGetRecord() begin Log.AddPart('lines.OnAfterGetRecord'); end;
    var Log: Codeunit "CPR Log";
}

page 50905 "CPR ListPlus"
{
    PageType = ListPlus; SourceTable = "CPR Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy'); end; }
            }
            part(Lines; "CPR Lines") { ApplicationArea = All; }
        }
    }
    var Log: Codeunit "CPR Log";
    protected var ViewBy: Enum "CPR Period";
}
