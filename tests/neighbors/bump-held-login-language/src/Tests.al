table 52820 "NB Lang Login Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// The login inserts a row: the run holds a login that wrote.
codeunit 52830 "NB Lang Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure SetLanguageAfterLogin()
    var
        Row: Record "NB Lang Login Row";
    begin
        if CurrentClientType() <> ClientType::Web then
            exit;
        Row."No." := 1;
        if Row.Insert() then;
        GlobalLanguage(1031);
        if LeaveAnError() then;
    end;

    [TryFunction]
    local procedure LeaveAnError()
    begin
        Error('NB login error');
    end;
}

// The hub runs the codeunits in id order in one session; this first one holds the run's one login, so the runner 130450
// codeunits below run in the session after the held login, the measured case.
codeunit 52826 "NB Lang Hub Holder"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Hub_HoldsTheLogin()
    var
        Row: Record "NB Lang Login Row";
    begin
        if Row.Count() <> 1 then
            Error('login rows %1', Row.Count());
    end;
}

/// On the hub, OnRun of a Codeunit-isolation codeunit reads no last error (HLSM_HubAfterSetCodeunit_First).
codeunit 52827 "NB Lang Hub Codeunit"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    var
        OnRunError: Text;

    trigger OnRun()
    begin
        OnRunError := GetLastErrorText();
    end;

    [Test]
    procedure Hub_CodeunitOnRunReadsNoLastError()
    begin
        if OnRunError <> '' then
            Error('OnRun read "%1"', OnRunError);
    end;
}

/// No cell reads the last error in OnRun under Function isolation: main's answer, the login's error.
codeunit 52828 "NB Lang Hub Function"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        OnRunError: Text;

    trigger OnRun()
    begin
        OnRunError := GetLastErrorText();
    end;

    [Test]
    procedure Hub_FunctionOnRunKeepsMainsAnswer()
    begin
        if OnRunError <> 'NB login error' then
            Error('OnRun read "%1"', OnRunError);
    end;
}

// No TestPermissions = Disabled here: under `--isolation required` that would run the codeunit on the hub.
/// Runner 130450 starts each codeunit with the session's own language, not the one the login set, and keeps what a test sets.
codeunit 52831 "NB Lang Runner First"
{
    Subtype = Test;

    var
        OnRunLanguage: Integer;

    trigger OnRun()
    begin
        OnRunLanguage := GlobalLanguage();
    end;

    [Test]
    procedure Language_OnRunAndFirstTest()
    begin
        if (OnRunLanguage <> 1033) or (GlobalLanguage() <> 1033) then
            Error('OnRun %1, test %2', OnRunLanguage, GlobalLanguage());
        GlobalLanguage(1030);
    end;

    [Test]
    procedure Language_KeptFromTheTestBefore()
    begin
        if GlobalLanguage() <> 1030 then
            Error('test %1', GlobalLanguage());
    end;
}

codeunit 52832 "NB Lang Runner Second"
{
    Subtype = Test;

    [Test]
    procedure Language_AfterACodeunitSetAnother()
    begin
        if GlobalLanguage() <> 1033 then
            Error('test %1', GlobalLanguage());
    end;
}
