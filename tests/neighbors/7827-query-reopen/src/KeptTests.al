// Neighbors of a second Query.Open while rows are left (al-runner issue 7827) that no cell measures: head refuses them as main does.
codeunit 50104 "NRO Kept Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed()
    var
        R: Record "NRO Row";
        I: Integer;
    begin
        R.DeleteAll();
        for I := 1 to 3 do begin
            R.Id := I;
            R.Insert();
        end;
    end;

    local procedure Expect(Got: Integer; Want: Integer)
    begin
        if Got <> Want then
            Error('%1, want %2', Got, Want);
    end;

    [Test]
    procedure Kept_TriggerRaises()
    var
        T: Query "NRO Trigger";
    begin
        Seed();
        T.SetMode(2);
        T.Open();
        T.Read();
        asserterror T.Open();
    end;

    [Test]
    procedure Kept_PlatformTable()
    var
        X: Query "NRO Platform";
    begin
        X.Open();
        X.Read();
        X.Open();
    end;

    [Test]
    procedure Kept_TriggerWrites()
    var
        T: Query "NRO Trigger";
    begin
        Seed();
        T.SetMode(3);
        T.Open();
        T.Read();
        T.Open();
    end;

    [Test]
    procedure Kept_JoinTypeOnTheFirstDataItem()
    var
        X: Query "NRO Root Join";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
    end;

    [Test]
    procedure Kept_TriggerReadsTheRowLimit()
    var
        X: Query "NRO Trigger";
    begin
        Seed();
        X.SetMode(6);
        X.Open();
        X.Read();
        X.Open();
    end;

    [Test]
    procedure Kept_ObsoleteQuery()
    var
        X: Query "NRO Obsolete";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
    end;

    [Test]
    procedure Kept_TriggerCatchesAnError()
    var
        X: Query "NRO Trigger";
    begin
        Seed();
        X.SetMode(7);
        X.Open();
        X.Read();
        X.Open();
    end;

    [Test]
    procedure Kept_TriggerCatchesTheErrorOfARowLimit()
    var
        X: Query "NRO Trigger";
    begin
        Seed();
        X.SetMode(8);
        X.Open();
        X.Read();
        X.Open();
    end;
}
