table 69412 "CMFK D1 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69410 "CMFK D1 Test"
{
    Subtype = Test;
}

codeunit 69411 "CMFK D1 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        M: Record "CodeUnit Metadata";
        Log: Record "CMFK D1 Log";
        Own: Record "CodeUnit Metadata";
        Later: Record "CodeUnit Metadata";
    begin
        // The codeunits of D2, an app with no dependency path to D1: whether they exist yet is not known.
        M.SetFilter(ID, '%1..%2', 69420, 69429);
        M.SetRange(SubType, M.SubType::Test);
        Log."Code" := 'TESTS';
        Log.Value := Format(M.Count());
        if Log.Insert() then;
        // A Get of the own install codeunit, and of the test app's codeunit (installed after this app).
        if not Own.Get(69411) then
            Own.Name := 'missing';
        Log."Code" := 'OWN';
        Log.Value := Own.Name;
        if Log.Insert() then;
        Log."Code" := 'LATER';
        Log.Value := Format(Later.Get(69490));
        if Log.Insert() then;
    end;
}
