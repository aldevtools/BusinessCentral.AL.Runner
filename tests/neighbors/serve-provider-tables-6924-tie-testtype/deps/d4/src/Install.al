table 69572 "CMFK TT D4 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69571 "CMFK TT D4 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "CMFK TT D4 Log";
    begin
        Log."Code" := 'D4';
        Log.Value := 'installed';
        if Log.Insert() then;
    end;
}
