table 69422 "CMFK D2 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69420 "CMFK D2 Test"
{
    Subtype = Test;
}

codeunit 69421 "CMFK D2 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        M: Record "CodeUnit Metadata";
        Log: Record "CMFK D2 Log";
        FK: Record "Feature Key";
        N: Integer;
    begin
        // Waldo's shape (al-runner issue 6924): the test codeunits in the own id range.
        M.SetFilter(ID, '%1..%2', 69420, 69429);
        M.SetRange(SubType, M.SubType::Test);
        Log."Code" := 'TESTS';
        Log.Value := Format(M.Count());
        if Log.Insert() then;
        // Feature Key: FindSet with filters on ID and Enabled, the two measured columns.
        FK.SetFilter(ID, '<>%1', '');
        FK.SetRange(Enabled, FK.Enabled::"All Users");
        if FK.FindSet() then
            repeat
                N += 1;
            until FK.Next() = 0;
        Log."Code" := 'KEYS';
        Log.Value := Format(N);
        if Log.Insert() then;
    end;
}
