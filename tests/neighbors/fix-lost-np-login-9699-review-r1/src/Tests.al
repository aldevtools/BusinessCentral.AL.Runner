// Review round 1 neighbors of the wrapper cache gate (assumption partner-login-wrapper-empty-cache): where else in the login
// code reads a cache. OwnTableFirst is the served shape (corpus PR 1571 cells L1 and G3, wrapper probe cell W1 in both
// kinds of session). ReadBeforeFill reads a cache in the login before the write that fills it: not measured, refused.
// ReadByOtherLoginSubscriber reads a cache from a second login subscriber, "NR Login Early", which runs after "NR Login"
// (the runner's order of login subscribers), so its read sees the state after the fill, which W1 measured.
codeunit 61480 "NR Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61481 "NR Review Tests"
{
    Subtype = Test;

    // The served shape: the cache's code first runs in the setup ask of the login subscriber's own write (the kind of
    // session where no earlier write loaded it).
    [Test]
    procedure OwnTableFirst()
    var
        C: Codeunit "NR Empty Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    // The filling login subscriber reads the cache before its write.
    [Test]
    procedure ReadBeforeFill()
    var
        C: Codeunit "NR Peek Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    // Another login subscriber of the app, run after the filling one, reads the cache and writes nothing.
    [Test]
    procedure ReadByOtherLoginSubscriber()
    var
        C: Codeunit "NR Early Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    [Test]
    procedure ReadsNothing()
    begin
    end;
}
