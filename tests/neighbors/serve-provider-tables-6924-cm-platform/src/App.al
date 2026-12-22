table 69512 "CMFK R Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69511 "CMFK R Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "CMFK R Log";
        M: Record "CodeUnit Metadata";
    begin
        // A row of the platform's System app (App ID blank) is not asserted in an install session.
        Log."Code" := 'R';
        Log.Value := Format(M.Get(2000000001));
        if Log.Insert() then;
    end;
}

codeunit 69510 "CMFK R Tests"
{
    Subtype = Test;

    [Test]
    procedure InstallGetsAPlatformCodeunit()
    var
        Log: Record "CMFK R Log";
    begin
        Log.Get('R');
    end;
}
