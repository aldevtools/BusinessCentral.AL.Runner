// The hub runs the codeunits in id order in one session. The first one holds the login.
codeunit 52810 "NB A Holder"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Holder_LoginLeftItsValue()
    var
        Memo: Codeunit "NB Login Memo";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('7', Format(Memo.Get()), 'value the login set');
    end;
}

// Changes the data a setup answer depends on, and asks for the setup of a table the login did not ask for.
codeunit 52825 "NB P Setup Data"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetupData_SwitchesOn()
    var
        Switch: Record "NB Switch";
    begin
        Switch.Code := 'ON';
        Switch.Insert();
        Commit();
    end;

    [Test]
    procedure SetupData_AsksForAnotherTable()
    var
        Other: Record "NB Other Row";
    begin
        Other."No." := 1;
        Other.Insert(true);
        Other.Delete();
        Commit();
    end;
}

// The counts reach these two codeunits only with --strict-order (flags.txt).
codeunit 52826 "NB Q Setup Codeunit"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Setup_CountOfAnEarlierAsk()
    var
        Asks: Codeunit "NB Ask Counter";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(Asks.Count(Database::"NB Other Row")), 'asks for the other table');
    end;
}

codeunit 52827 "NB R Setup Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetupDisabled_CountOfAnEarlierAsk()
    var
        Asks: Codeunit "NB Ask Counter";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(Asks.Count(Database::"NB Other Row")), 'asks for the other table');
    end;
}
