// Neighbors of al-runner issue 6924: the pinned cells of testpage/RzUpdateFromValidate.al (writer RZG) and the pages next to them.
// Data: A G1, B G2, C G1, D G2, E G1, F G2 (corpus: the same rows as the RZG cells).
table 69300 "N11014 Line"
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
        key(ByGroup; "Group Code") { }
    }
}

table 69301 "N11014 Log"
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

codeunit 69302 "N11014 Log Mgt"
{
    procedure Seed()
    var
        Line: Record "N11014 Line";
        Keys: Text;
        Groups: Text;
        I: Integer;
    begin
        Line.DeleteAll();
        Keys := 'ABCDEF';
        Groups := '121212';
        for I := 1 to 6 do begin
            Line.Init();
            Line."No." := CopyStr(Keys, I, 1);
            Line."Group Code" := 'G' + CopyStr(Groups, I, 1);
            Line.Insert();
        end;
        Clear();
    end;

    procedure Clear()
    var
        Log: Record "N11014 Log";
    begin
        Log.DeleteAll();
    end;

    procedure Add(Value: Text)
    var
        Log: Record "N11014 Log";
    begin
        Log.Id := Count() + 1;
        Log.Txt := CopyStr(Value, 1, MaxStrLen(Log.Txt));
        Log.Insert();
    end;

    procedure Take() Result: Text
    var
        Log: Record "N11014 Log";
    begin
        if Log.FindSet() then
            repeat
                if Result <> '' then
                    Result += ';';
                Result += Log.Txt;
            until Log.Next() = 0;
        Clear();
    end;

    local procedure Count(): Integer
    var
        Log: Record "N11014 Log";
    begin
        exit(Log.Count());
    end;
}

