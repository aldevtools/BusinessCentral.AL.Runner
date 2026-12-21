// Two install routines of this app write "NC Log" in the company part: SystemCreatedAt of those rows is answered
// (assumption install-row-created-at); SystemModifiedAt and SystemRowVersion of them stay refused (ADR-046 amendment 3).
table 52900 "NC Log"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } field(2; Who; Text[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 52910 "NC Install A"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Row: Record "NC Log";
    begin
        Row."No." := 1;
        Row.Who := 'A';
        Row.Insert();
        Row."No." := 2;
        Row.Who := 'A2';
        Row.Insert();
    end;
}

codeunit 52911 "NC Install B"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Row: Record "NC Log";
    begin
        Row."No." := 3;
        Row.Who := 'B';
        Row.Insert();
    end;
}

codeunit 52920 "NC Tests"
{
    Subtype = Test;

    local procedure LoginTime(): DateTime
    var
        Active: Record "Active Session";
    begin
        Active.SetRange("Session ID", SessionId());
        Active.FindFirst();
        exit(Active."Login Datetime");
    end;

    [Test]
    procedure TestWrittenRow_CreatedAt_Read()
    var
        Row: Record "NC Log";
        T: DateTime;
    begin
        Row."No." := 9;
        Row.Who := 'T';
        Row.Insert();
        T := Row.SystemCreatedAt;
        Row.FindLast();
        T := Row.SystemCreatedAt;
        if T = 0DT then
            Error('no time');
    end;

    [Test]
    procedure InstallRows_OneRoutineTable_CreatedAt_BeforeSessionLogin()
    var
        Row: Record "NC One Log";
        Latest: DateTime;
    begin
        Row.FindSet();
        repeat
            if Row.SystemCreatedAt > Latest then
                Latest := Row.SystemCreatedAt;
        until Row.Next() = 0;
        if not (Latest < LoginTime()) then
            Error('latest row %1, login %2', Latest, LoginTime());
    end;

    [Test]
    procedure InstallRows_LoginReadFirst_ThenRowTime()
    var
        Row: Record "NC One Log";
        Login: DateTime;
    begin
        Login := LoginTime();
        Row.FindFirst();
        if not (Row.SystemCreatedAt < Login) then
            Error('row %1, login %2', Row.SystemCreatedAt, Login);
    end;

    [Test]
    procedure InstallRows_LoginReadTwice_AroundARowRead()
    var
        Row: Record "NC One Log";
        First: DateTime;
        T: DateTime;
    begin
        First := LoginTime();
        Row.FindFirst();
        T := Row.SystemCreatedAt;
        if First <> LoginTime() then
            Error('login changed from %1 to %2', First, LoginTime());
    end;

    [Test]
    procedure Login_NotAfterCurrentDateTime()
    begin
        if LoginTime() > CurrentDateTime() then
            Error('login after CurrentDateTime');
    end;

    [Test]
    procedure Login_NotAfterARowTheTestInserts()
    var
        Row: Record "NC Log";
    begin
        Row."No." := 10;
        Row.Insert();
        Row.Get(10);
        if LoginTime() > Row.SystemCreatedAt then
            Error('login after the row the test inserted');
    end;

    [Test]
    procedure SessionTable_LoginMatchesActiveSession()
    var
        Sess: Record Session;
    begin
        Sess.SetRange("My Session", true);
        Sess.FindFirst();
        if CreateDateTime(Sess."Login Date", Sess."Login Time") <> LoginTime() then
            Error('session %1 %2, active session %3', Sess."Login Date", Sess."Login Time", LoginTime());
    end;

    [Test]
    procedure ServerInstance_LastActive_NotAfterNow()
    var
        Server: Record "Server Instance";
    begin
        Server.Get(ServiceInstanceId());
        if (Server."Last Active" = 0DT) or (Server."Last Active" > CurrentDateTime()) then
            Error('last active %1, now %2', Server."Last Active", CurrentDateTime());
    end;
}

codeunit 52921 "NC Row Order Tests"
{
    Subtype = Test;

    local procedure LoginTime(): DateTime
    var
        Active: Record "Active Session";
    begin
        Active.SetRange("Session ID", SessionId());
        Active.FindFirst();
        exit(Active."Login Datetime");
    end;

    [Test]
    procedure InstallRows_LatestCreatedAt_BeforeSessionLogin()
    var
        Row: Record "NC Log";
        Latest: DateTime;
    begin
        Row.FindSet();
        repeat
            if Row.SystemCreatedAt > Latest then
                Latest := Row.SystemCreatedAt;
        until Row.Next() = 0;
        if not (Latest < LoginTime()) then
            Error('latest row %1, login %2', Latest, LoginTime());
    end;

    [Test]
    procedure InstallRows_TwoRowsOfOneRoutine_CreatedAtOrder()
    var
        Row: Record "NC Log";
        First: DateTime;
    begin
        Row.SetRange(Who, 'A');
        Row.FindFirst();
        First := Row.SystemCreatedAt;
        Row.SetRange(Who, 'A2');
        Row.FindFirst();
        if not (First <= Row.SystemCreatedAt) then
            Error('A %1, A2 %2', First, Row.SystemCreatedAt);
    end;
}

codeunit 52922 "NC Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure InstallRows_ModifiedAt_Read()
    var
        Row: Record "NC Log";
        T: DateTime;
    begin
        Row.FindFirst();
        T := Row.SystemModifiedAt;
    end;

    [Test]
    procedure InstallRows_RowVersion_Read()
    var
        Row: Record "NC Log";
        V: BigInteger;
    begin
        Row.FindFirst();
        V := Row.SystemRowVersion;
    end;

    [Test]
    procedure InstallRows_OneRoutineTable_ModifiedAt_Read()
    var
        Row: Record "NC One Log";
        T: DateTime;
    begin
        Row.FindFirst();
        T := Row.SystemModifiedAt;
    end;
}

// Two test codeunits under Disabled isolation: the first writes a row and keeps its login, the second reads both. The
// second sees the login its install gave, and the row of the first is not before it.
table 52930 "NC Carry"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } field(2; Login; DateTime) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 52931 "NC Disabled A"
{
    Subtype = Test;
    TestIsolation = Disabled;

    [Test]
    procedure Disabled_A_StoresLogin()
    var
        Active: Record "Active Session";
        Carry: Record "NC Carry";
    begin
        Active.SetRange("Session ID", SessionId());
        Active.FindFirst();
        Carry."No." := 1;
        Carry.Login := Active."Login Datetime";
        Carry.Insert();
    end;
}

codeunit 52932 "NC Disabled B"
{
    Subtype = Test;
    TestIsolation = Disabled;

    [Test]
    procedure Disabled_B_SameLoginAndNotBeforeTheRowOfA()
    var
        Active: Record "Active Session";
        Carry: Record "NC Carry";
    begin
        Active.SetRange("Session ID", SessionId());
        Active.FindFirst();
        Carry.Get(1);
        if Carry.Login <> Active."Login Datetime" then
            Error('another login than the first codeunit saw');
        if Carry.SystemCreatedAt < Active."Login Datetime" then
            Error('row of the first codeunit before the login');
    end;
}
