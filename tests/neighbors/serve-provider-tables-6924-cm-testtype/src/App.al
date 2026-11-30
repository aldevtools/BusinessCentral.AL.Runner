table 69502 "CMFK R Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69501 "CMFK R Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "CMFK R Log";
        M: Record "CodeUnit Metadata";
    begin
        // TestType is not measured in an install session.
        M.Get(69500);
        Log."Code" := 'R';
        Log.Value := Format(M.TestType);
        if Log.Insert() then;
    end;
}

codeunit 69500 "CMFK R Tests"
{
    Subtype = Test;

    [Test]
    procedure InstallReadsTestType()
    var
        Log: Record "CMFK R Log";
    begin
        Log.Get('R');
    end;
}
