codeunit 81120 "LIS Assert Error"
{
    Subtype = Test;

    [Test]
    procedure Test_AssertErrorGoesBackToLogin()
    var
        Login: Codeunit "LIS Login";
    begin
        Login.SetKey('vTest');
        asserterror Error('roll back');
        if Login.ReadKey() <> 'vLogin' then
            Error('read %1', Login.ReadKey());
    end;
}

codeunit 81121 "LIS Isolation Function"
{
    Subtype = Test;
    RequiredTestIsolation = Function;

    [Test]
    procedure Test_Function1_Delete()
    var
        Login: Codeunit "LIS Login";
    begin
        if not Login.DeleteKey() then
            Error('not there');
    end;

    [Test]
    procedure Test_Function2_NextTest()
    var
        Login: Codeunit "LIS Login";
    begin
        if Login.ReadKey() <> 'vLogin' then
            Error('read %1', Login.ReadKey());
    end;
}

codeunit 81122 "LIS Isolation Codeunit"
{
    Subtype = Test;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Test_Codeunit1_Set()
    var
        Login: Codeunit "LIS Login";
    begin
        Login.SetKey('vTest');
    end;

    [Test]
    procedure Test_Codeunit2_NextTest()
    var
        Login: Codeunit "LIS Login";
    begin
        if Login.ReadKey() <> 'vTest' then
            Error('read %1', Login.ReadKey());
    end;
}

codeunit 81123 "LIS Isolation Codeunit Next"
{
    Subtype = Test;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Test_NextCodeunitReadsLogin()
    var
        Login: Codeunit "LIS Login";
    begin
        if Login.ReadKey() <> 'vLogin' then
            Error('read %1', Login.ReadKey());
    end;
}

codeunit 81124 "LIS Isolation Disabled"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Test_Disabled1_Set()
    var
        Login: Codeunit "LIS Login";
    begin
        Login.SetKey('vTest');
    end;

    [Test]
    procedure Test_Disabled2_NextTest()
    var
        Login: Codeunit "LIS Login";
    begin
        if Login.ReadKey() <> 'vTest' then
            Error('read %1', Login.ReadKey());
    end;

    [Test]
    procedure Test_Disabled3_BackgroundSessionLogsInAgain()
    var
        Login: Codeunit "LIS Login";
        Row: Record "LIS Row";
        SessionNo: Integer;
    begin
        if Row.Get(2) then
            Row.Delete();
        Commit();
        StartSession(SessionNo, Codeunit::"LIS Session Job");
        Sleep(1000);
        SelectLatestVersion();
        Row.Get(2);
        if (Row.Name <> 'vLogin') or (Login.ReadKey() <> 'vLogin') then
            Error('session %1 parent %2', Row.Name, Login.ReadKey());
    end;
}

codeunit 81125 "LIS Session Job"
{
    trigger OnRun()
    var
        Login: Codeunit "LIS Login";
        Row: Record "LIS Row";
    begin
        Row."Entry No." := 2;
        Row.Name := CopyStr(Login.ReadKey(), 1, MaxStrLen(Row.Name));
        Row.Insert();
        Commit();
    end;
}
