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
        Q: Query "CMFK D1 Q";
        Log: Record "CMFK D1 Log";
    begin
        // D1 has no dependency path to D2, D3 and D4. It reads TestType of its own test codeunit only through a query column.
        // Corpus PR 1752: TestType holds the test session's value in every install session, so the read does not depend on
        // the install order.
        Q.SetRange(ID, 69410);
        Q.Open();
        if Q.Read() then
            Log.Value := Format(Q.TestType);
        Log."Code" := 'QTT';
        if Log.Insert() then;
    end;
}

query 69413 "CMFK D1 Q"
{
    elements
    {
        dataitem(M; "CodeUnit Metadata")
        {
            column(ID; ID) { }
            column(TestType; TestType) { }
        }
    }
}
