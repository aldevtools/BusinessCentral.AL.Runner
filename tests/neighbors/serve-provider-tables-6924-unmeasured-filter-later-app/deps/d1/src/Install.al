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
        M2: Record "CodeUnit Metadata";
        Log: Record "CMFK R7 D1 Log";
    begin
        // Codeunit 69600 is the test codeunit of the root app, installed after D1. A filter on TestType (not measured by
        // corpus PR 1730) must not bring its row back (corpus PR 1752: the test session's rows of the apps that have rows).
        M2.SetRange(ID, 69600);
        Log.Value := Format(M2.Count());
        M2.SetRange(TestType, M2.TestType::UnitTest);
        Log.Value += '/' + Format(M2.Count());
        Log."Code" := 'TT';
        if Log.Insert() then;
    end;
}
