// Review of al-runner PR 10241, finding H3: a storage call made by one of the test runner's steps around each test (here
// codeunit 130301 "Reset State Before Test Run", which the runner runs before every test method when it is loaded) is not
// the codeunit's own read of what an earlier codeunit left in number sequences. Main counted only the codeunit's own
// reach (its tests, their handler functions and its OnRun).

codeunit 130301 "Reset State Before Test Run"
{
    // A runner step: it makes an IsolatedStorage call before every test method.
    trigger OnRun()
    begin
        if IsolatedStorage.Contains('RS59970') then;
    end;
}

codeunit 59970 "RS Refused Writer"
{
    // The writer: makes a number sequence, commits, then a Confirm outside a test method stops it.
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('RS59970');
        Commit();
        if Confirm('go on?') then;
    end;

    [Test]
    procedure W_RunsAfterItsOnRun()
    begin
    end;
}

codeunit 59971 "RS Reader Plain"
{
    // Cell 1: its own code makes no storage call; only the runner step before its test does. Main: pass.
    Subtype = Test;

    [Test]
    procedure R1_OnlyTheRunnerStepCallsStorage()
    begin
        if 1 + 1 <> 2 then
            Error('arithmetic');
    end;
}

codeunit 59972 "RS Reader Own Call"
{
    // Cell 2: its own test reads the writer's sequence. Main: not run.
    Subtype = Test;

    [Test]
    procedure R2_ItsTestCallsStorage()
    begin
        if not NumberSequence.Exists('RS59970') then
            Error('no sequence');
    end;
}
