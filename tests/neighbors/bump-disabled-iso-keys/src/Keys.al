codeunit 78620 "IK Sets"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Writes()
    begin
        IsolatedStorage.Set('IK-NEW', 'v');
        IsolatedStorage.Set('IK-TWICE', 'v');
        IsolatedStorage.Set('IK-TWICE', 'w');
        IsolatedStorage.Set('IK-AGAIN', 'v');
        IsolatedStorage.Delete('IK-AGAIN');
        IsolatedStorage.Set('IK-AGAIN', 'v');
        IsolatedStorage.SetEncrypted('IK-ENC', 'v');
        IsolatedStorage.Set('IK-COMPANY', 'v', DataScope::Company);
    end;
}

codeunit 78621 "IK Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure NewKey_IsFound()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-NEW', T) then
            Error('missing');
    end;

    [Test]
    procedure SetTwice_MainAnswer()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-TWICE', T) then
            Error('missing');
    end;

    [Test]
    procedure SetDeleteSet_MainAnswer()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-AGAIN', T) then
            Error('missing');
    end;

    [Test]
    procedure Encrypted_MainAnswer()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-ENC', T) then
            Error('missing');
    end;

    [Test]
    procedure CompanyScope_MainAnswer()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-COMPANY', DataScope::Company, T) then
            Error('missing');
    end;
}
