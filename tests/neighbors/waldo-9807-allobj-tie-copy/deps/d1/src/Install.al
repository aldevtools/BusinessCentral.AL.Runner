table 68212 "AOY D1 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 68211 "AOY D1 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "AOY D1 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        R: Codeunit "AOY D1 Read";
        O: Record AllObj;
        O2: Record AllObj;
    begin
        O.Get(O."Object Type"::Codeunit, 68213);
        O2 := O;
        Put('V', O2."Object Name");
    end;
}

codeunit 68213 "AOY D1 Read"
{
}
