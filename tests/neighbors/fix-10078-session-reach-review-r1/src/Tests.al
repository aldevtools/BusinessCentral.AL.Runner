// Hub, Disabled: holds the run's one login, then fills the setup a later login reads.
codeunit 52740 "SR1 A Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_FillsSetup()
    var
        Setup: Record "SR1 Setup";
    begin
        Setup.Code := 'LANG';
        Setup.Insert();
        Setup.Code := 'BIND';
        Setup.Insert();
        Commit();
    end;
}

// Hub, Codeunit isolation: takes the held login, whose session language and bindings differ from a fresh login's.
codeunit 52741 "SR1 H Codeunit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure H_ReadsLoginLanguage()
    begin
        if GlobalLanguage() = 0 then
            Error('no language');
    end;

    [Test]
    procedure H_RaisesLoginBoundEvent()
    var
        Pub: Codeunit "SR1 Pub";
    begin
        Pub.Raise();
    end;

    [Test]
    procedure H_ReadsNothing()
    begin
        if 1 + 2 <> 3 then
            Error('sum');
    end;
}
