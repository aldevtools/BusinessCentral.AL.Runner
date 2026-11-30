table 69532 "CMFK R Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69531 "CMFK R Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "CMFK R Log";
        FK: Record "Feature Key";
    begin
        // A read after a Modify of Enabled in install code (FK3, not measured) keeps main's answer: no difference.
        FK.FindFirst();
        FK.Enabled := FK.Enabled::"All Users";
        FK.Modify();
        Log."Code" := 'R';
        Log.Value := Format(FK.Count());
        if Log.Insert() then;
    end;
}

codeunit 69530 "CMFK R Tests"
{
    Subtype = Test;

    [Test]
    procedure InstallReadsFeatureKeyAfterModify()
    var
        Log: Record "CMFK R Log";
    begin
        Log.Get('R');
    end;
}
