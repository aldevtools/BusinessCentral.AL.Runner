table 69432 "CMFK D3 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69430 "CMFK D3 Test"
{
    Subtype = Test;
}

codeunit 69431 "CMFK D3 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        M: Record "CodeUnit Metadata";
        Log: Record "CMFK D3 Log";
    begin
        // Waldo's shape (al-runner issue 6924): the test codeunits in the own id range.
        M.SetFilter(ID, '%1..%2', 69430, 69439);
        M.SetRange(SubType, M.SubType::Test);
        Log."Code" := 'TESTS';
        Log.Value := Format(M.Count());
        if Log.Insert() then;
    end;
}
