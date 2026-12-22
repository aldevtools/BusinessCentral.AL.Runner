table 68122 "AOU D2 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 68121 "AOU D2 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "AOU D2 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        R: Codeunit "AOU D2 Read";
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Table, 68122);
        Put('V', O."Object Name");
    end;
}

codeunit 68123 "AOU D2 Read"
{
}
