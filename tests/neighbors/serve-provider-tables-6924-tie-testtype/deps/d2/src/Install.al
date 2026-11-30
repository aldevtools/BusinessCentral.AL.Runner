table 69542 "CMFK TT D2 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69541 "CMFK TT D2 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "CMFK TT D2 Log";
    begin
        Log."Code" := 'D2';
        Log.Value := 'installed';
        if Log.Insert() then;
    end;
}
