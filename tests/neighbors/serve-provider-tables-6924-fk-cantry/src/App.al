table 69522 "CMFK R Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69521 "CMFK R Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "CMFK R Log";
        FK: Record "Feature Key";
    begin
        // Can Try is not measured in an install session.
        if FK.FindFirst() then;
        Log."Code" := 'R';
        Log.Value := Format(FK."Can Try");
        if Log.Insert() then;
    end;
}

codeunit 69520 "CMFK R Tests"
{
    Subtype = Test;

    [Test]
    procedure InstallReadsFeatureKeyCanTry()
    var
        Log: Record "CMFK R Log";
    begin
        Log.Get('R');
    end;
}
