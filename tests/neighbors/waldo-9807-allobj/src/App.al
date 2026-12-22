table 69891 "AO T Data"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 69890 "AO Tests"
{
    Subtype = Test;

    local procedure Check(Value: Text; Expected: Text; What: Text)
    begin
        if Value <> Expected then
            Error('%1: %2, expected %3', What, Value, Expected);
    end;

    [Test]
    procedure InstallFindsItsOwnTableInBothTables()
    var
        L1: Record "AO D1 Log";
        L2: Record "AO D2 Log";
    begin
        L1.Get('CAPOWN');
        L2.Get('CAPOWN');
        Check(L1.Value + L2.Value, 'YesYes', 'own table in AllObjWithCaption');
    end;

    [Test]
    procedure InstallSeesTheTestSessionsPackageId()
    var
        L1: Record "AO D1 Log";
        O: Record AllObj;
    begin
        L1.Get('PKG');
        O.Get(O."Object Type"::Table, 69812);
        Check(L1.Value, Format(O."App Package ID"), 'own package id');
    end;

    [Test]
    procedure InstallDoesNotSeeATableOfAnAppInstalledLater()
    var
        L1: Record "AO D1 Log";
    begin
        L1.Get('LATER');
        Check(L1.Value, 'No', 'table of the test app');
    end;

    [Test]
    procedure InstallCountsTheTestSessionsRowsOfItsPackage()
    var
        L2: Record "AO D2 Log";
        O: Record AllObj;
    begin
        L2.Get('COUNT');
        O.Get(O."Object Type"::Table, 69822);
        O.SetRange("App Package ID", O."App Package ID");
        Check(L2.Value, Format(O.Count()), 'rows of the own package');
    end;
}
