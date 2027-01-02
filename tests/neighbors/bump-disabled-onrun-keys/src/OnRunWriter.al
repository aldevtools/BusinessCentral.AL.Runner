// The writing codeunit's own tests. BC's values (corpus PR 2941, content commit b2e47712b7d6,
// OnRunIsoRerunCarry.al): runner 130450 gives the writer's own test what the second run of OnRun did, the
// TestRunnerHub what one run did. A test that fails leaves the store unknown for every codeunit after it, on main and
// head alike, so the 130450 writer with BC's values comes last. The writers with no earlier codeunit that sets a key
// are in ../bump-disabled-onrun-writer-alone.
codeunit 78649 "OK Writer Setup"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-W-HUB-EARLIER', 'v', DataScope::Module);
        IsolatedStorage.Set('OK-W-OUTSIDE-EARLIER', 'v', DataScope::Module);
        IsolatedStorage.Set('OK-W-HANDLER-EARLIER', 'v', DataScope::Module);
        IsolatedStorage.Set('OK-W-RUN-EARLIER', 'v', DataScope::Module);
    end;

    [Test]
    procedure Sets()
    begin
    end;
}

codeunit 78650 "OK W Hub Toggle Behind"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Toggle('OK-W-HUB-EARLIER');
        Probe.SecondValue('OK-W-HUB-SECOND');
    end;

    [Test]
    procedure Toggle()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Expect('OK-W-HUB-EARLIER', 'absent');
    end;

    [Test]
    procedure SecondValue()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Expect('OK-W-HUB-SECOND', 'first');
    end;
}

// A writer outside the chain (no RequiredTestIsolation). BC runs its OnRun twice too: the first run deletes the key, the
// second sets it again (the 28 series, minor 5: a standalone probe app, its cell "PW Toggles").
codeunit 78651 "OK W Outside Toggle"
{
    Subtype = Test;

    trigger OnRun()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Toggle('OK-W-OUTSIDE-EARLIER');
    end;

    [Test]
    procedure Reads()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Expect('OK-W-OUTSIDE-EARLIER', 'v');
    end;
}

// Handler functions keep a codeunit on runner 130450. Not measured on BC: not run on main and head alike.
codeunit 78652 "OK W Handler Toggle"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Toggle('OK-W-HANDLER-EARLIER');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure Reads()
    var
        Probe: Codeunit "OK Probe";
    begin
        Message('m');
        Probe.Expect('OK-W-HANDLER-EARLIER', 'absent');
    end;

    [MessageHandler]
    procedure Msg(M: Text[1024])
    begin
    end;
}

codeunit 78653 "OK W Run Toggle Behind"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Toggle('OK-W-RUN-EARLIER');
        Probe.SecondValue('OK-W-RUN-SECOND');
    end;

    [Test]
    procedure Toggle()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Expect('OK-W-RUN-EARLIER', 'v');
    end;

    [Test]
    procedure SecondValue()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Expect('OK-W-RUN-SECOND', 'second');
    end;
}
