table 69722 "CMFK R7F D2 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69721 "CMFK R7F D2 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "CMFK R7F D2 Log";
    begin
        Log."Code" := 'D2';
        Log.Value := 'installed';
        if Log.Insert() then;
    end;
}
