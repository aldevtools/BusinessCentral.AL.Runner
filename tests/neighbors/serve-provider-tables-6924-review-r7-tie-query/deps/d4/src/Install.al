table 69442 "CMFK D4 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69440 "CMFK D4 Test"
{
    Subtype = Test;
}

codeunit 69441 "CMFK D4 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        M: Record "CodeUnit Metadata";
        Log: Record "CMFK D4 Log";
    begin
        // Waldo's shape (al-runner issue 6924): the test codeunits in the own id range.
        M.SetFilter(ID, '%1..%2', 69440, 69449);
        M.SetRange(SubType, M.SubType::Test);
        Log."Code" := 'TESTS';
        Log.Value := Format(M.Count());
        if Log.Insert() then;
    end;
}
