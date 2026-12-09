// Neighbours of runner_rollback.rs `measured_commits` and `main_count` (review round 2 of PR 10177): a commit of another kind
// than Commit() before the Nexts. Position P of corpus PR 1884 SeqCompanyBoundaryFunction.al: test A runs the kind and then
// the first Next of the codeunit, B reads Current = Base+1. Company sequences made by "NQ Install", but NQPE (every company).

// A: a guarded Codeunit.Run that inserts a row, then the Next (1884 GW P): kept.
codeunit 55234 "NQ GP Guarded Run Then Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_GuardedRunNext()
    begin
        Calls.Note('NQPG');
        if not Codeunit.Run(Codeunit::"NQ Writer") then Error('run failed');
        if NumberSequence.Next('NQPG') = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQPG', 1);
    end;
}

// A: an isolated event whose subscriber inserts a row, then the Next (1884 IW P): kept.
codeunit 55235 "NQ IP Isolated Event Then Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";
        Events: Codeunit "NQ Events";

    [Test]
    procedure A_IsolatedEventNext()
    begin
        Calls.Note('NQPI');
        Events.OnWrite();
        if NumberSequence.Next('NQPI') = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQPI', 1);
    end;
}

// A: an unguarded Codeunit.Run that inserts a row, then the Next (1884 UW P): kept.
codeunit 55236 "NQ UP Unguarded Run Then Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_UnguardedRunNext()
    begin
        Calls.Note('NQPU');
        Codeunit.Run(Codeunit::"NQ Writer");
        if NumberSequence.Next('NQPU') = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQPU', 1);
    end;
}

// A: a report run in its own transaction world that inserts a row and commits it, then the Next (no cell: main's count,
// no Commit() in the test): kept.
codeunit 55237 "NQ RP Report Run Then Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_ReportRunNext()
    begin
        Calls.Note('NQPR');
        Report.Run(Report::"NQ Update Report");
        if NumberSequence.Next('NQPR') = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQPR', 1);
    end;
}

// A: the report run, the Next, then a Commit() (outside main's count, and no cell has a report run before a Next):
// refused at B, as on main.
codeunit 55238 "NQ RL Report Run Next Commit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_ReportRunNextCommit()
    begin
        Calls.Note('NQPL');
        Report.Run(Report::"NQ Update Report");
        if NumberSequence.Next('NQPL') = 0 then;
        Commit();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQPL', 1);
    end;
}

// A: an isolated event whose subscriber makes a guarded run itself, then the Next (no cell: main's count): kept.
codeunit 55239 "NQ SP Subscriber Run Then Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";
        Events: Codeunit "NQ Events";

    [Test]
    procedure A_SubscriberRunNext()
    begin
        Calls.Note('NQPS');
        Events.OnGuardedRun();
        if NumberSequence.Next('NQPS') = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQPS', 1);
    end;
}

// A: a guarded run, an isolated event, two Nexts and a Commit() after them (1884 P and A composed): kept.
codeunit 55240 "NQ GA Kinds Around First Nexts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";
        Events: Codeunit "NQ Events";

    [Test]
    procedure A_KindsNextsCommit()
    begin
        Calls.Note('NQPA');
        if not Codeunit.Run(Codeunit::"NQ Writer") then Error('run failed');
        Events.OnWrite();
        if NumberSequence.Next('NQPA') = 0 then;
        if NumberSequence.Next('NQPA') = 0 then;
        Commit();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQPA', 2);
    end;
}

// Every company: A takes a Next; B runs a guarded run and then one Next (no cell: main's count, corpus PR 1749 C1c): kept, C
// reads Base+2. The same on a company sequence is NQ GB (refused).
codeunit 55241 "NQ GL Guarded Run Second Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.NoteEvery('NQPE');
        if NumberSequence.Next('NQPE', false) = 0 then;
    end;

    [Test]
    procedure B_GuardedRunNext()
    begin
        if not Codeunit.Run(Codeunit::"NQ Writer") then Error('run failed');
        if NumberSequence.Next('NQPE', false) = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.ExpectEvery('NQPE', 2);
    end;
}
