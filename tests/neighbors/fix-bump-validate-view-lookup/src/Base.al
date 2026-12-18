table 75650 "LLM Setting"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Primary Key"; Code[10]) { DataClassification = SystemMetadata; }
        field(2; "Resource No."; Code[20]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "Primary Key") { Clustered = true; } }
}

codeunit 75655 "LLM Log"
{
    SingleInstance = true;
    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        if Entries <> '' then
            Entries += ';';
        Entries += Entry;
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;
}

table 75651 "LLM Resource"
{
    DataClassification = SystemMetadata;
    LookupPageId = "LLM Resource List";
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Group Code"; Code[20]) { DataClassification = SystemMetadata; }
        field(3; "Region Code"; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Name; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnModify()
    var
        Log: Codeunit "LLM Log";
    begin
        Log.Add('T-mod ' + Rec."No." + ' ' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Error('LLM table modify refused');
    end;
}

page 75652 "LLM Resource List"
{
    PageType = List;
    SourceTable = "LLM Resource";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { repeater(Lines) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

page 75653 "LLM Resource Part"
{
    PageType = ListPart;
    SourceTable = "LLM Resource";
    layout { area(Content) { repeater(Lines) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
}
