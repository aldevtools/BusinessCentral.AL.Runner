table 69562 "CMFK TT D3 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69561 "CMFK TT D3 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "CMFK TT D3 Log";
    begin
        Log."Code" := 'D3';
        Log.Value := 'installed';
        if Log.Insert() then;
    end;
}
