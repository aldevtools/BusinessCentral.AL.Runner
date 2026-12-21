// The run's one login on the hub is held by the first Disabled codeunit; the later codeunits take its session state.
codeunit 52910 "NJ L1 Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure L1_LoginLeftTheJsonObject()
    var
        Objs: Codeunit "NJ Object Holder";
        Assert: Codeunit "NJ Assert";
    begin
        Assert.Equal('Yes', Format(Objs.Has()), 'json object at login');
        Commit();
    end;
}

codeunit 52911 "NJ L2 Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure L2_ReadsTheJsonObject()
    var
        Objs: Codeunit "NJ Object Holder";
        Assert: Codeunit "NJ Assert";
    begin
        Assert.Equal('Yes', Format(Objs.Has()), 'json object L1 saw');
    end;

    // A reader of another SingleInstance codeunit does not read the JSON value.
    [Test]
    procedure L2_ReadsTheOtherSingleInstance()
    var
        Pages: Codeunit "NJ Page Holder";
        Assert: Codeunit "NJ Assert";
    begin
        Assert.Equal('7', Format(Pages.Int()), 'int the login set');
    end;

    [Test]
    procedure L2_PageVariableOpensAfterTheLogin()
    var
        Pages: Codeunit "NJ Page Holder";
    begin
        Pages.OpenAndClose();
    end;
}

codeunit 52912 "NJ L3 Codeunit"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure L3_ReadsTheJsonObject()
    var
        Objs: Codeunit "NJ Object Holder";
        Assert: Codeunit "NJ Assert";
    begin
        Assert.Equal('Yes', Format(Objs.Has()), 'json object in a Codeunit-isolated one');
    end;

    [Test]
    procedure L3_ReadsTheOtherSingleInstance()
    var
        Pages: Codeunit "NJ Page Holder";
        Assert: Codeunit "NJ Assert";
    begin
        Assert.Equal('7', Format(Pages.Int()), 'int the login set');
    end;
}
