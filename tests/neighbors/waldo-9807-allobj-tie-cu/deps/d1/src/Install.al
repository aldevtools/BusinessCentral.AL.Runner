table 68112 "AOU D1 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 68111 "AOU D1 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "AOU D1 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        R: Codeunit "AOU D1 Read";
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Codeunit, 68113);
        Put('V', O."Object Name");
    end;
}

codeunit 68113 "AOU D1 Read"
{
}
