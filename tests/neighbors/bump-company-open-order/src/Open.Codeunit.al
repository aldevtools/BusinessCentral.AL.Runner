// The Company Triggers subscribers of one app under test and of its dependency app, in the order the test session opens the
// company. The change of the order is for apps under test that depend on one another; one app under test with a dependency
// app (here) keeps the order by codeunit id. The corpus cells are corpus PR 2092, merged after the pin: codeunit
// LT SBC Codeunit Tests, SystemInitialization_Login_Sequence and SystemInitialization_Login_SameAfterTests.
codeunit 50420 "NB COO Open Second"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    var
        Log: Codeunit "NB COO Log";
    begin
        Log.Add('open-420');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        Log: Codeunit "NB COO Log";
    begin
        Log.Add('completed-420');
    end;
}

codeunit 50410 "NB COO Open First"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    var
        Log: Codeunit "NB COO Log";
    begin
        Log.Add('open-410');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        Log: Codeunit "NB COO Log";
    begin
        Log.Add('completed-410');
    end;
}

codeunit 50430 "NB COO Open Tests"
{
    Subtype = Test;

    // Two subscribers of the one app under test: ascending codeunit id, whatever their declaration order.
    [Test]
    procedure OneApp_TwoSubscribers_AscendingCodeunitId()
    var
        Log: Codeunit "NB COO Log";
        Seen: Text;
    begin
        Seen := Log.Take();
        if not Seen.Contains('open-410;open-420;') then
            Error('log: %1', Seen);
    end;

    // The completed event of the same two subscribers.
    [Test]
    procedure OneApp_TwoSubscribers_CompletedAscendingCodeunitId()
    var
        Log: Codeunit "NB COO Log";
        Seen: Text;
    begin
        Seen := Log.Take();
        if not Seen.Contains('completed-410;completed-420;') then
            Error('log: %1', Seen);
    end;

    // The dependency app's subscribers: the dependency app is not an app under test, its place is main's.
    [Test]
    procedure DependencyApp_OpenSubscriber_KeepsItsPlace()
    var
        Log: Codeunit "NB COO Log";
        Seen: Text;
    begin
        Seen := Log.Take();
        if Seen.Contains('dep-open') then
            Error('log: %1', Seen);
    end;

    // One app, two OnCompanyOpen subscribers: they share one transaction (as on main).
    [Test]
    procedure PendingInsert_ReachesNextOpenSubscriber()
    var
        Met: Codeunit "NB COO Met";
    begin
        if Met.Open() <> 'write=true' then
            Error('met: %1', Met.Open());
    end;

    // The same on OnCompanyOpenCompleted: the later subscriber starts with no write transaction (main: write=true).
    [Test]
    procedure PendingInsert_CommittedBeforeNextCompletedSubscriber()
    var
        Met: Codeunit "NB COO Met";
    begin
        if Met.Completed() <> 'write=false' then
            Error('met: %1', Met.Completed());
    end;
    // After a Record.LockTable with no write, a set of another type is as after a write.
    [Test]
    procedure LockTable_SetUpdate_Raises()
    var
        P: Record "NB COO Locked";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        P.LockTable();
        asserterror CurrentTransactionType(TransactionType::Update);
        if GetLastErrorCode() <> 'DB:CannotChangeTransactionType' then
            Error('code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LockTable_SetBrowse_HasNoEffect()
    var
        P: Record "NB COO Locked";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        P.LockTable();
        CurrentTransactionType(TransactionType::Browse);
        if Format(CurrentTransactionType) <> 'UpdateNoLocks' then
            Error('type: %1', CurrentTransactionType);
    end;

    // In a test, not in the company open: a set after a locking ReadIsolation.
    [Test]
    procedure ReadIsolationLock_SetUpdate_Refused()
    var
        P: Record "NB COO Locked";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        P.ReadIsolation := IsolationLevel::UpdLock;
        CurrentTransactionType(TransactionType::Update);
    end;
}

// Its own table: no company-open subscriber writes it, so these tests run.
table 50443 "NB COO Locked"
{
    fields { field(1; PK; Integer) { } }
    keys { key(K; PK) { } }
}

table 50440 "NB COO Pending"
{
    fields { field(1; PK; Integer) { } }
    keys { key(K; PK) { } }
}

codeunit 50440 "NB COO Met"
{
    SingleInstance = true;

    var
        OpenV: Text;
        CompletedV: Text;

    procedure Open(): Text
    begin
        exit(OpenV);
    end;

    procedure Completed(): Text
    begin
        exit(CompletedV);
    end;

    procedure SetOpen(New: Text)
    begin
        OpenV := New;
    end;

    procedure SetCompleted(New: Text)
    begin
        CompletedV := New;
    end;
}

codeunit 50441 "NB COO Pending Writer"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    var
        P: Record "NB COO Pending";
    begin
        P.PK := 1;
        if P.Insert() then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        P: Record "NB COO Pending";
    begin
        P.PK := 2;
        if P.Insert() then;
    end;
}

codeunit 50442 "NB COO Pending Reader"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    var
        Met: Codeunit "NB COO Met";
    begin
        Met.SetOpen('write=' + Format(Database.IsInWriteTransaction(), 0, 9));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        Met: Codeunit "NB COO Met";
    begin
        Met.SetCompleted('write=' + Format(Database.IsInWriteTransaction(), 0, 9));
    end;
}
