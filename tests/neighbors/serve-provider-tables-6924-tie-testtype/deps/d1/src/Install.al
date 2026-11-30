table 69532 "CMFK TT D1 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69531 "CMFK TT D1 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        M: Record "CodeUnit Metadata";
        Log: Record "CMFK TT D1 Log";
    begin
        // TestType is not measured in an install session, and D2 has no dependency path to D1: which app installs first is not known.
        M.Get(69531);
        Log."Code" := 'TT';
        Log.Value := Format(M.TestType);
        if Log.Insert() then;
    end;
}
