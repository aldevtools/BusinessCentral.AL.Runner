// Hub, Disabled codeunits: the first holds the run's one login (it ran on an empty "SR1 Setup"); each leaves the setup row
// the Codeunit-isolation codeunit after it reads, so that codeunit takes the held login in the hub session, where a
// login of its own on the same rows would leave other session state.
codeunit 52740 "SR1 A Lang"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_LeavesLang()
    var
        Lib: Codeunit "SR1 Lib";
    begin
        Lib.Leave('LANG');
    end;
}

// A login of its own would set GlobalLanguage 1031; the held login did not.
codeunit 52741 "SR1 H Lang"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure H_Lang_SetupRow()
    var
        Lib: Codeunit "SR1 Lib";
    begin
        Lib.Left('LANG');
    end;

    [Test]
    procedure H_Lang_ReadsLanguage()
    begin
        if GlobalLanguage() = 1031 then
            Error('language of a later login');
    end;

    [Test]
    procedure H_Lang_ReadsNothing()
    begin
        if 1 + 2 <> 3 then
            Error('sum');
    end;
}

codeunit 52742 "SR1 A Bind"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_LeavesBind()
    var
        Lib: Codeunit "SR1 Lib";
    begin
        Lib.Leave('BIND');
    end;
}

// A login of its own would bind "SR1 Bound Sub"; the held login did not.
codeunit 52743 "SR1 H Bind"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure H_Bind_SetupRow()
    var
        Lib: Codeunit "SR1 Lib";
    begin
        Lib.Left('BIND');
    end;

    [Test]
    procedure H_Bind_RaisesBoundEvent()
    var
        Pub: Codeunit "SR1 Pub";
    begin
        Pub.Raise();
    end;

    [Test]
    procedure H_Bind_ReadsNothing()
    begin
        if 1 + 2 <> 3 then
            Error('sum');
    end;
}

codeunit 52744 "SR1 A Date"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_LeavesDate()
    var
        Lib: Codeunit "SR1 Lib";
    begin
        Lib.Leave('DATE');
    end;
}

// A login of its own would set WorkDate to 2020-01-01; the held login did not.
codeunit 52745 "SR1 H Date"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure H_Date_SetupRow()
    var
        Lib: Codeunit "SR1 Lib";
    begin
        Lib.Left('DATE');
    end;

    [Test]
    procedure H_Date_ReadsWorkDate()
    begin
        if WorkDate() = DMY2Date(1, 1, 2020) then
            Error('work date of a later login');
    end;

    [Test]
    procedure H_Date_ReadsNothing()
    begin
        if 1 + 2 <> 3 then
            Error('sum');
    end;
}

codeunit 52746 "SR1 A None"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_LeavesNone()
    var
        Lib: Codeunit "SR1 Lib";
    begin
        Lib.Leave('NONE');
    end;
}

// Control: a login of its own leaves the same session state as the held login, only one more login row.
codeunit 52747 "SR1 H None"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure H_None_SetupRow()
    var
        Lib: Codeunit "SR1 Lib";
    begin
        Lib.Left('NONE');
    end;

    [Test]
    procedure H_None_ReadsLanguage()
    begin
        if GlobalLanguage() = 1031 then
            Error('language of a later login');
    end;

    [Test]
    procedure H_None_ReadsNothing()
    begin
        if 1 + 2 <> 3 then
            Error('sum');
    end;
}
