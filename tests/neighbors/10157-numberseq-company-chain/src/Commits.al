// Neighbours of the commit count of runner_rollback.rs `next_kept` (review round 1 of PR 10177): every commit kind AL code
// reaches is counted (Session::commit_as). Position B of corpus PR 1884 SeqCompanyBoundaryFunction.al: A takes a Next, B
// takes a Next and then the commit kind, C reads Current = Base+2 (company sequences made by "NQ Install").
table 55220 "NQ Row"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 55221 "NQ Writer"
{
    trigger OnRun()
    var
        Row: Record "NQ Row";
    begin
        Row.Init();
        Row.Insert();
    end;
}

codeunit 55222 "NQ Events"
{
    [IntegrationEvent(false, false, true)]
    procedure OnWrite()
    begin
    end;

    [IntegrationEvent(false, false, true)]
    procedure OnCommit()
    begin
    end;

    [IntegrationEvent(false, false, true)]
    procedure OnGuardedRun()
    begin
    end;
}

codeunit 55223 "NQ Subscribers"
{
    EventSubscriberInstance = StaticAutomatic;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NQ Events", 'OnWrite', '', false, false)]
    local procedure Write()
    var
        Row: Record "NQ Row";
    begin
        Row.Init();
        Row.Insert();
    end;

    // The subscriber's own Commit() (no cell measures it).
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NQ Events", 'OnCommit', '', false, false)]
    local procedure WriteCommit()
    var
        Row: Record "NQ Row";
    begin
        Row.Init();
        Row.Insert();
        Commit();
    end;

    // A guarded run inside the subscriber (a commit the subscriber makes itself, of another kind than Commit()).
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NQ Events", 'OnGuardedRun', '', false, false)]
    local procedure GuardedRun()
    begin
        if not Codeunit.Run(Codeunit::"NQ Writer") then Error('run failed');
    end;
}

// TransactionType = Update: the run enters its own transaction world and commits its row when it returns
// (record/TestTxModelReportRun.al:177-196, Test07), the runner log's World commit.
report 55224 "NQ Update Report"
{
    ProcessingOnly = true;
    TransactionType = Update;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        Row: Record "NQ Row";
    begin
        Row.Init();
        Row.Insert();
    end;
}

// B: a row insert and Commit() after its Next (1884 CM): kept, C reads Base+2.
codeunit 55225 "NQ CM Commit After Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQKM');
        if NumberSequence.Next('NQKM') = 0 then;
    end;

    [Test]
    procedure B_NextCommit()
    var
        Row: Record "NQ Row";
    begin
        if NumberSequence.Next('NQKM') = 0 then;
        Row.Init();
        Row.Insert();
        Commit();
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('NQKM', 2);
    end;
}

// B: a guarded Codeunit.Run that inserts a row after its Next (1884 GW): kept.
codeunit 55226 "NQ GR Guarded Run After Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQKG');
        if NumberSequence.Next('NQKG') = 0 then;
    end;

    [Test]
    procedure B_NextGuardedRun()
    begin
        if NumberSequence.Next('NQKG') = 0 then;
        if not Codeunit.Run(Codeunit::"NQ Writer") then Error('run failed');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('NQKG', 2);
    end;
}

// B: an isolated event whose subscriber inserts a row, after its Next (1884 IW): kept.
codeunit 55227 "NQ IE Isolated Event Then Read"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";
        Events: Codeunit "NQ Events";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQKE');
        if NumberSequence.Next('NQKE') = 0 then;
    end;

    [Test]
    procedure B_NextIsolatedEvent()
    begin
        if NumberSequence.Next('NQKE') = 0 then;
        Events.OnWrite();
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('NQKE', 2);
    end;
}

// B: an unguarded Codeunit.Run that inserts a row, after its Next (1884 UW): kept.
codeunit 55228 "NQ UR Unguarded Run After Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQKU');
        if NumberSequence.Next('NQKU') = 0 then;
    end;

    [Test]
    procedure B_NextUnguardedRun()
    begin
        if NumberSequence.Next('NQKU') = 0 then;
        Codeunit.Run(Codeunit::"NQ Writer");
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('NQKU', 2);
    end;
}

// B: the subscriber of an isolated event commits itself after B's Next (no cell): refused at C.
codeunit 55229 "NQ IS Isolated Subscr Commit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";
        Events: Codeunit "NQ Events";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQKS');
        if NumberSequence.Next('NQKS') = 0 then;
    end;

    [Test]
    procedure B_NextSubscriberCommit()
    begin
        if NumberSequence.Next('NQKS') = 0 then;
        Events.OnCommit();
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('NQKS', 2);
    end;
}

// B: a report run in its own transaction world (TransactionType = Update) that inserts a row and commits it, after its
// Next (served after the last Next).
codeunit 55230 "NQ RR Report Run After Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQKR');
        if NumberSequence.Next('NQKR') = 0 then;
    end;

    [Test]
    procedure B_NextReportRun()
    begin
        if NumberSequence.Next('NQKR') = 0 then;
        Report.Run(Report::"NQ Update Report", false);
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('NQKR', 2);
    end;
}

// OnRun makes a guarded Codeunit.Run (a commit of another kind than Commit()); A takes a Next: not measured, main's result kept (served at
// B, flagged): the OnRun check counts AL Commit() statements only (docs/probes-needed.md row "Commit kinds inside OnRun before the first Next").
codeunit 55231 "NQ OG OnRun Guarded Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if not Codeunit.Run(Codeunit::"NQ Writer") then Error('run failed');
    end;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQKO');
        if NumberSequence.Next('NQKO') = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQKO', 1);
    end;
}

// B: a guarded Codeunit.Run before its Next (a commit of another kind before a Next): refused at C, as a Commit() there (NQ CL).
codeunit 55232 "NQ GB Guarded Run Before Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQKB');
        if NumberSequence.Next('NQKB') = 0 then;
    end;

    [Test]
    procedure B_GuardedRunNext()
    begin
        if not Codeunit.Run(Codeunit::"NQ Writer") then Error('run failed');
        if NumberSequence.Next('NQKB') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('NQKB', 2);
    end;
}

// A: a Next and then two commits of two kinds (Commit(), then a guarded run): kept, in the codeunit's first test too.
codeunit 55233 "NQ CF Commits After First Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_NextCommits()
    begin
        Calls.Note('NQKF');
        if NumberSequence.Next('NQKF') = 0 then;
        Commit();
        if not Codeunit.Run(Codeunit::"NQ Writer") then Error('run failed');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQKF', 1);
    end;
}
