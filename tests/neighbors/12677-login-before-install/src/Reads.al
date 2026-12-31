codeunit 81150 "LIS2 Reads"
{
    Subtype = Test;

    // The login appends to a key named by its session: the install session's login wrote another key.
    [Test]
    procedure Test_ReadKeyOfThisSession()
    var
        Login: Codeunit "LIS2 Login";
    begin
        if Login.ReadKey(Login.SessionKey()) <> 'x' then
            Error('read %1', Login.ReadKey(Login.SessionKey()));
    end;

    // The login of the install session stored the same value before: the login of the test session changed nothing.
    [Test]
    procedure Test_ReadConstantKey()
    var
        Login: Codeunit "LIS2 Login";
    begin
        if Login.ReadKey('LisConst') <> 'vLogin' then
            Error('read %1', Login.ReadKey('LisConst'));
    end;

    // The login read the value it had stored again unchanged.
    [Test]
    procedure Test_ReadCopyOfConstantKey()
    var
        Login: Codeunit "LIS2 Login";
    begin
        if Login.ReadKey('LisCopy') <> 'vLogin' then
            Error('read %1', Login.ReadKey('LisCopy'));
    end;

    [Test]
    procedure Test_InstallSessionHasItsOwnId()
    var
        Login: Codeunit "LIS2 Login";
    begin
        if Login.ReadKey('LisInstallId') in ['<none>', Format(SessionId())] then
            Error('read %1', Login.ReadKey('LisInstallId'));
    end;

    [Test]
    procedure Test_InstallSessionHasItsActiveSessionRow()
    var
        Login: Codeunit "LIS2 Login";
    begin
        if Login.ReadKey('LisInstallActive') <> 'true' then
            Error('read %1', Login.ReadKey('LisInstallActive'));
    end;

    [Test]
    procedure Test_InstallSessionHasItsSessionRow()
    var
        Login: Codeunit "LIS2 Login";
    begin
        if Login.ReadKey('LisInstallRow') <> 'true' then
            Error('read %1', Login.ReadKey('LisInstallRow'));
    end;
}

codeunit 81151 "LIS2 Isolation Function"
{
    Subtype = Test;
    RequiredTestIsolation = Function;

    [Test]
    procedure Test_Function1_Delete()
    var
        Login: Codeunit "LIS2 Login";
    begin
        if not Login.DeleteKey('LisConst') then
            Error('not there');
    end;

    [Test]
    procedure Test_Function2_NextTest()
    var
        Login: Codeunit "LIS2 Login";
    begin
        if Login.ReadKey('LisConst') <> 'vLogin' then
            Error('read %1', Login.ReadKey('LisConst'));
    end;
}
