// Codeunits that stop in OnRun after a call that may start a session: an id known only at run time that starts none, one that
// starts one, a static call, and StartSession in the OnRun itself. The company open of the session writes a row that an earlier
// codeunit named and that main therefore holds back. BC 28.5 has the row after every start and none after the quiet target.
table 50200 "PBC Row" { fields { field(1; K; Code[10]) { } } keys { key(PK; K) { Clustered = true; } } }
table 50201 "PBC Flag" { fields { field(1; K; Code[10]) { } } keys { key(PK; K) { Clustered = true; } } }

codeunit 50200 "PBC Quiet"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50201 "PBC Starter"
{
    trigger OnRun()
    var
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"PBC Quiet");
        Sleep(3000);
    end;
}

codeunit 50202 "PBC Open Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var
        Flag: Record "PBC Flag";
        R: Record "PBC Row";
    begin
        if CurrentClientType() <> ClientType::Background then
            exit;
        if Flag.FindFirst() then begin
            R.K := Flag.K;
            if R.Insert() then;
        end;
    end;
}

codeunit 50203 "PBC Flags"
{
    procedure Put(K: Code[10])
    var
        Flag: Record "PBC Flag";
    begin
        Flag.DeleteAll();
        Flag.K := K;
        Flag.Insert();
        Commit();
    end;
}

codeunit 50210 "PBC Partial Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure ReadsTheRowAndFails()
    var
        R: Record "PBC Row";
    begin
        if R.IsEmpty() then;
        Error('boom');
    end;
}

codeunit 50211 "PBC Runtime Quiet"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Flags: Codeunit "PBC Flags";
        Target: Integer;
    begin
        Flags.Put('QUIET');
        Target := Codeunit::"PBC Quiet";
        Codeunit.Run(Target);
        Sleep(3000);
        Error('stopped');
    end;

    [Test]
    procedure NeverRunsQuiet()
    begin
    end;
}

codeunit 50212 "PBC Quiet Later"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure QuietRowIsNotThere()
    var
        R: Record "PBC Row";
    begin
        if R.Get('QUIET') then
            Error('the row is there');
    end;
}

codeunit 50213 "PBC Runtime Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Flags: Codeunit "PBC Flags";
        Target: Integer;
    begin
        Flags.Put('RUNTIME');
        Target := Codeunit::"PBC Starter";
        Codeunit.Run(Target);
        Error('stopped');
    end;

    [Test]
    procedure NeverRunsRuntime()
    begin
    end;
}

codeunit 50214 "PBC Runtime Later"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure RuntimeRowIsNotThere()
    var
        R: Record "PBC Row";
    begin
        if R.Get('RUNTIME') then
            Error('the row is there');
    end;
}

codeunit 50215 "PBC Static Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Flags: Codeunit "PBC Flags";
    begin
        Flags.Put('STATIC');
        Codeunit.Run(Codeunit::"PBC Starter");
        Error('stopped');
    end;

    [Test]
    procedure NeverRunsStatic()
    begin
    end;
}

codeunit 50216 "PBC Static Later"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure StaticRowIsNotThere()
    var
        R: Record "PBC Row";
    begin
        if R.Get('STATIC') then
            Error('the row is there');
    end;
}

codeunit 50217 "PBC Direct Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Flags: Codeunit "PBC Flags";
        Id: Integer;
    begin
        Flags.Put('DIRECT');
        StartSession(Id, Codeunit::"PBC Quiet");
        Sleep(3000);
        Error('stopped');
    end;

    [Test]
    procedure NeverRunsDirect()
    begin
    end;
}

codeunit 50218 "PBC Direct Later"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure DirectRowIsNotThere()
    var
        R: Record "PBC Row";
    begin
        if R.Get('DIRECT') then
            Error('the row is there');
    end;
}

// A test that reads nothing passes on both sides, so the two runs are compared.
codeunit 50249 "PBC Control"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsNothing()
    begin
    end;
}
