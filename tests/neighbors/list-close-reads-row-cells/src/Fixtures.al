table 78440 "CRD Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "CRD List G";

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[50]) { }
        field(3; "Host No."; Code[10]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 78441 "CRD Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "Row No."; Code[10]) { TableRelation = "CRD Row"; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 78440 "CRD Log"
{
    SingleInstance = true;

    var
        Entries: List of [Text];

    procedure Add(Entry: Text)
    begin
        Entries.Add(Entry);
    end;

    // More than 12 entries: the count, the first three and the last three.
    procedure Take() Taken: Text
    var
        i: Integer;
    begin
        for i := 1 to Entries.Count() do
            if (Entries.Count() <= 12) or (i <= 3) or (i > Entries.Count() - 3) then
                Taken += Entries.Get(i) + ' ';
        Taken := Taken.TrimEnd(' ');
        if Entries.Count() > 12 then
            Taken := Format(Entries.Count()) + ': ' + Taken;
        Clear(Entries);
    end;
}

report 78440 "CRD Request G"
{
    ProcessingOnly = true;
    UseRequestPage = true;
    ApplicationArea = All;
    UsageCategory = None;

    requestpage
    {
        SourceTable = "CRD Row";

        layout
        {
            area(Content)
            {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            }
        }

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            Log.Add('Q' + Rec."No.");
            exit(true);
        end;

        trigger OnClosePage()
        begin
            Log.Add('X' + Rec."No.");
        end;
    }

    var
        Log: Codeunit "CRD Log";
}
