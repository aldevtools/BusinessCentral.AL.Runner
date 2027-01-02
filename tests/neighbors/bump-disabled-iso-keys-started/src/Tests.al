// Each pair is one cell: a codeunit under Disabled isolation starts a session that sets a key, and the next codeunit reads it.
// The last codeunit reads every key again under Codeunit isolation, after all codeunits under Disabled isolation.

codeunit 50310 "SK A Run Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Tools: Codeunit "SK Tools";
        Id: Integer;
    begin
        Commit();
        StartSession(Id, Codeunit::"SK Run Commits");
        Tools.Started(Id);
    end;
}

codeunit 50311 "SK B Run Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure KeyIsThere()
    var
        Tools: Codeunit "SK Tools";
    begin
        Tools.IsThere('SK_RUN_C');
    end;
}

codeunit 50312 "SK A Run Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Tools: Codeunit "SK Tools";
        Id: Integer;
    begin
        Commit();
        StartSession(Id, Codeunit::"SK Run Plain");
        Tools.Started(Id);
    end;
}

codeunit 50313 "SK B Run Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure KeyIsThere()
    var
        Tools: Codeunit "SK Tools";
    begin
        Tools.IsThere('SK_RUN_P');
    end;
}

codeunit 50314 "SK A Other Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Tools: Codeunit "SK Tools";
        Id: Integer;
    begin
        Commit();
        StartSession(Id, Codeunit::"SK Other Commits", Tools.OtherCompany());
        Tools.Started(Id);
    end;
}

codeunit 50315 "SK B Other Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure KeyIsThere()
    var
        Tools: Codeunit "SK Tools";
    begin
        Tools.IsThere('SK_OTHER_C');
    end;
}

codeunit 50316 "SK A Other Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Tools: Codeunit "SK Tools";
        Id: Integer;
    begin
        Commit();
        StartSession(Id, Codeunit::"SK Other Plain", Tools.OtherCompany());
        Tools.Started(Id);
    end;
}

codeunit 50317 "SK B Other Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure KeyIsThere()
    var
        Tools: Codeunit "SK Tools";
    begin
        Tools.IsThere('SK_OTHER_P');
    end;
}

codeunit 50318 "SK A Completed Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Tools: Codeunit "SK Tools";
        Id: Integer;
    begin
        Tools.Arm('COMPLETED', true, 'SK_COMPLETED_C');
        StartSession(Id, Codeunit::"SK Quiet");
        Tools.Started(Id);
    end;
}

codeunit 50319 "SK B Completed Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure KeyIsThere()
    var
        Tools: Codeunit "SK Tools";
    begin
        Tools.IsThere('SK_COMPLETED_C');
    end;
}

codeunit 50320 "SK A Completed Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Tools: Codeunit "SK Tools";
        Id: Integer;
    begin
        Tools.Arm('COMPLETED', false, 'SK_COMPLETED_P');
        StartSession(Id, Codeunit::"SK Quiet");
        Tools.Started(Id);
    end;
}

codeunit 50321 "SK B Completed Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure KeyIsThere()
    var
        Tools: Codeunit "SK Tools";
    begin
        Tools.IsThere('SK_COMPLETED_P');
    end;
}

codeunit 50322 "SK A Open Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Tools: Codeunit "SK Tools";
        Id: Integer;
    begin
        Tools.Arm('OPEN', true, 'SK_OPEN_C');
        StartSession(Id, Codeunit::"SK Quiet");
        Tools.Started(Id);
    end;
}

codeunit 50323 "SK B Open Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure KeyIsThere()
    var
        Tools: Codeunit "SK Tools";
    begin
        Tools.IsThere('SK_OPEN_C');
    end;
}

codeunit 50324 "SK A Open Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Tools: Codeunit "SK Tools";
        Id: Integer;
    begin
        Tools.Arm('OPEN', false, 'SK_OPEN_P');
        StartSession(Id, Codeunit::"SK Quiet");
        Tools.Started(Id);
    end;
}

codeunit 50325 "SK B Open Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure KeyIsThere()
    var
        Tools: Codeunit "SK Tools";
    begin
        Tools.IsThere('SK_OPEN_P');
    end;
}

codeunit 50326 "SK A Login Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Tools: Codeunit "SK Tools";
        Id: Integer;
    begin
        Tools.Arm('LOGIN', true, 'SK_LOGIN_C');
        StartSession(Id, Codeunit::"SK Quiet");
        Tools.Started(Id);
    end;
}

codeunit 50327 "SK B Login Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure KeyIsThere()
    var
        Tools: Codeunit "SK Tools";
    begin
        Tools.IsThere('SK_LOGIN_C');
    end;
}

codeunit 50328 "SK A Login Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Tools: Codeunit "SK Tools";
        Id: Integer;
    begin
        Tools.Arm('LOGIN', false, 'SK_LOGIN_P');
        StartSession(Id, Codeunit::"SK Quiet");
        Tools.Started(Id);
    end;
}

codeunit 50329 "SK B Login Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure KeyIsThere()
    var
        Tools: Codeunit "SK Tools";
    begin
        Tools.IsThere('SK_LOGIN_P');
    end;
}

codeunit 50330 "SK A Other Open Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Tools: Codeunit "SK Tools";
        Id: Integer;
    begin
        Tools.Arm('COMPLETED', false, 'SK_OTHER_OPEN_P');
        StartSession(Id, Codeunit::"SK Quiet", Tools.OtherCompany());
        Tools.Started(Id);
    end;
}

codeunit 50331 "SK B Other Open Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure KeyIsThere()
    var
        Tools: Codeunit "SK Tools";
    begin
        Tools.IsThere('SK_OTHER_OPEN_P');
    end;
}

codeunit 50332 "SK A Fail Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Tools: Codeunit "SK Tools";
        Id: Integer;
    begin
        Tools.Arm('NOWHERE', false, '');
        StartSession(Id, Codeunit::"SK Fail Commits");
        Tools.Started(Id);
    end;
}

codeunit 50333 "SK B Fail Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure KeyIsThere()
    var
        Tools: Codeunit "SK Tools";
    begin
        Tools.IsThere('SK_FAIL_C');
    end;
}

codeunit 50334 "SK A Fail Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Tools: Codeunit "SK Tools";
        Id: Integer;
    begin
        Tools.Arm('NOWHERE', false, '');
        StartSession(Id, Codeunit::"SK Fail Plain");
        Tools.Started(Id);
    end;
}

codeunit 50335 "SK B Fail Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure KeyIsNotThere()
    begin
        if IsolatedStorage.Contains('SK_FAIL_P') then
            Error('SK_FAIL_P is there');
    end;
}

codeunit 50340 "SK C Later Codeunit"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure RunCommits()
    begin
        Tools.IsThere('SK_RUN_C');
    end;

    [Test]
    procedure RunPlain()
    begin
        Tools.IsThere('SK_RUN_P');
    end;

    [Test]
    procedure OtherCommits()
    begin
        Tools.IsThere('SK_OTHER_C');
    end;

    [Test]
    procedure OtherPlain()
    begin
        Tools.IsThere('SK_OTHER_P');
    end;

    [Test]
    procedure CompletedCommits()
    begin
        Tools.IsThere('SK_COMPLETED_C');
    end;

    [Test]
    procedure CompletedPlain()
    begin
        Tools.IsThere('SK_COMPLETED_P');
    end;

    [Test]
    procedure OpenCommits()
    begin
        Tools.IsThere('SK_OPEN_C');
    end;

    [Test]
    procedure OpenPlain()
    begin
        Tools.IsThere('SK_OPEN_P');
    end;

    [Test]
    procedure LoginCommits()
    begin
        Tools.IsThere('SK_LOGIN_C');
    end;

    [Test]
    procedure LoginPlain()
    begin
        Tools.IsThere('SK_LOGIN_P');
    end;

    [Test]
    procedure OtherOpenPlain()
    begin
        Tools.IsThere('SK_OTHER_OPEN_P');
    end;

    [Test]
    procedure FailCommits()
    begin
        Tools.IsThere('SK_FAIL_C');
    end;

    [Test]
    procedure FailPlain_IsNotThere()
    begin
        if IsolatedStorage.Contains('SK_FAIL_P') then
            Error('SK_FAIL_P is there');
    end;

    var
        Tools: Codeunit "SK Tools";
}
