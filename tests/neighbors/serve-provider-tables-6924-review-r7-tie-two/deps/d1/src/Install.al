table 69612 "CMFK R7 D1 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69611 "CMFK R7 D1 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        M: Record "CodeUnit Metadata";
        Log: Record "CMFK R7 D1 Log";
    begin
        // TestType is not measured in an install session, and D2 has no dependency path to D1: which app installs first
        // is not known. D2's install writes only its own table, so every install order leaves the same database.
        M.Get(69611);
        Log."Code" := 'TT';
        Log.Value := Format(M.TestType);
        if Log.Insert() then;
    end;
}
