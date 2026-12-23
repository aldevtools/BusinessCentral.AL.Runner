// Neighbors of al-runner issue 11014, review round 1: the app of the base page for the cross-app cells (X1, X2).

table 69400 "N11014D Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Group Code"; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 69401 "N11014D Log"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[100]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 69402 "N11014D Log Mgt"
{
    procedure Seed()
    var
        Line: Record "N11014D Line";
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Line.Init();
            Line."No." := CopyStr('ABCDEF', I, 1);
            Line."Group Code" := 'G' + CopyStr('121212', I, 1);
            Line.Insert();
        end;
        Clear();
    end;

    procedure Clear()
    var
        Log: Record "N11014D Log";
    begin
        Log.DeleteAll();
    end;

    procedure Add(Value: Text)
    var
        Log: Record "N11014D Log";
    begin
        Log.Id := Log.Count() + 1;
        Log.Txt := CopyStr(Value, 1, MaxStrLen(Log.Txt));
        Log.Insert();
    end;

    procedure Take() Result: Text
    var
        Log: Record "N11014D Log";
    begin
        if Log.FindSet() then
            repeat
                if Result <> '' then
                    Result += ';';
                Result += Log.Txt;
            until Log.Next() = 0;
        Clear();
    end;
}

page 69403 "N11014D Base"
{
    PageType = List;
    SourceTable = "N11014D Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field("Group Code"; Rec."Group Code") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014D Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}

page 69404 "N11014D Base Sub"
{
    PageType = List;
    SourceTable = "N11014D Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field("Group Code"; Rec."Group Code") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014D Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}

page 69405 "N11014D Base X2"
{
    PageType = List;
    SourceTable = "N11014D Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field("Group Code"; Rec."Group Code") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014D Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}
