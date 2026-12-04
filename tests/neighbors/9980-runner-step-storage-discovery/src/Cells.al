// Review of al-runner PR 10241, finding H3, cell 3: BcContainerHelper's discovery pass runs an OnRun trigger that makes a
// number sequence. A later codeunit whose own code makes no storage call, while a runner step before each of its tests
// (codeunit 130301 "Reset State Before Test Run") makes one. Main counted only the codeunit's own reach.

codeunit 130301 "Reset State Before Test Run"
{
    // A runner step: it makes an IsolatedStorage call before every test method.
    trigger OnRun()
    begin
        if IsolatedStorage.Contains('RD59980') then;
    end;
}

codeunit 59980 "RD Sequence Maker"
{
    // Its OnRun makes a number sequence the first time it runs (the discovery pass).
    Subtype = Test;

    trigger OnRun()
    begin
        if not NumberSequence.Exists('RD59980') then
            NumberSequence.Insert('RD59980');
    end;

    [Test]
    procedure M_RunsAfterItsOnRun()
    begin
    end;
}

codeunit 59981 "RD Reader Plain"
{
    // Cell 3: its own code makes no storage call; only the runner step before its test does. Main: pass.
    Subtype = Test;

    [Test]
    procedure R3_OnlyTheRunnerStepCallsStorage()
    begin
        if 1 + 1 <> 2 then
            Error('arithmetic');
    end;
}
