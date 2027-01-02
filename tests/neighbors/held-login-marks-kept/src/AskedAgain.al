// Main's answers, kept: what BC keeps of an ask that is rolled back, past a bind, or made by a write in another company is
// not measured.
// "Rolled Back": asked first in a codeunit whose work is rolled back. "Bind Between": asked in the first codeunit, written
// again after a manual subscriber of the setup event was bound. "Other Company": asked in the first codeunit by a write
// through ChangeCompany, written again in the session's company. "Started": asked in the first codeunit, written again by a
// session StartSession starts in the same or another company, which asks for itself (corpus:"LT Table Trigger Setup Calls"/Setup_AskedPerTable). Apart
// from `held-login-marks`, whose tests fail on main and then stop the later codeunits of its run.
table 78635 "HLM Rolled Back" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 78636 "HLM Bind Between" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 78637 "HLM Other Company" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 78638 "HLM Started" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 78639 "HLM Started Result"
{
    DataPerCompany = false;
    fields { field(1; No; Integer) { } field(2; Asks; Integer) { } field(3; Runs; Integer) { } }
    keys { key(PK; No) { } }
}

codeunit 78637 "HLM Bound Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", GetDatabaseTableTriggerSetup, '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;
}

codeunit 78635 "HLM State"
{
    SingleInstance = true;

    procedure SetLate() begin Late := true; end;
    procedure IsLate(): Boolean begin exit(Late); end;
    procedure Asked() begin Asks += 1; end;
    procedure Raised() begin Runs += 1; end;
    procedure Reset() begin Asks := 0; Runs := 0; end;
    procedure GetAsks(): Integer begin exit(Asks); end;
    procedure GetRuns(): Integer begin exit(Runs); end;
    procedure Want(WantAsks: Integer; WantRuns: Integer)
    begin
        if (Asks <> WantAsks) or (Runs <> WantRuns) then
            Error('asks %1, runs %2', Asks, Runs);
    end;

    var
        Late: Boolean;
        Asks: Integer;
        Runs: Integer;
}

codeunit 78636 "HLM Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", GetDatabaseTableTriggerSetup, '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        State: Codeunit "HLM State";
    begin
        if (TableId < 78635) or (TableId > 78638) then
            exit;
        State.Asked();
        OnDatabaseInsert := State.IsLate();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", OnDatabaseInsert, '', false, false)]
    local procedure Inserted(RecRef: RecordRef)
    var
        State: Codeunit "HLM State";
    begin
        if RecRef.Number in [78635 .. 78638] then
            State.Raised();
    end;
}

codeunit 78638 "HLM Started Writer"
{
    trigger OnRun()
    var
        R: Record "HLM Started";
        Result: Record "HLM Started Result";
        State: Codeunit "HLM State";
    begin
        State.SetLate();
        R.No := 10 + Result.Count();
        R.Insert();
        Result.No := R.No;
        Result.Asks := State.GetAsks();
        Result.Runs := State.GetRuns();
        Result.Insert();
    end;
}

codeunit 78640 "HLM A First"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure AsksFirst()
    var
        Between: Record "HLM Bind Between";
        Other: Record "HLM Other Company";
        Started: Record "HLM Started";
        Company: Record Company;
        State: Codeunit "HLM State";
    begin
        State.Reset();
        Between.Insert();
        Started.Insert();
        State.Want(2, 0);
        Company.Name := 'HLM OTHER';
        Company.Insert();
        Other.ChangeCompany(Company.Name);
        Other.Insert();
        State.Want(3, 0);
        Commit();
        State.SetLate();
    end;
}

codeunit 78642 "HLM C Rolls Back"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure AsksAndIsRolledBack()
    var
        R: Record "HLM Rolled Back";
        State: Codeunit "HLM State";
    begin
        State.Reset();
        R.Insert();
        State.Want(1, 1);
    end;
}

codeunit 78643 "HLM D Later"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure AfterRollback_Insert()
    var
        R: Record "HLM Rolled Back";
        State: Codeunit "HLM State";
    begin
        State.Reset();
        R.Insert();
        State.Want(1, 1);
    end;

    [Test]
    procedure AfterOtherCompany_Insert()
    var
        R: Record "HLM Other Company";
        State: Codeunit "HLM State";
    begin
        State.Reset();
        R.Insert();
        State.Want(1, 1);
    end;

    [Test]
    procedure BoundBetween_Insert()
    var
        R: Record "HLM Bind Between";
        State: Codeunit "HLM State";
        Bound: Codeunit "HLM Bound Subs";
    begin
        State.Reset();
        BindSubscription(Bound);
        R.No := 1;
        R.Insert();
        State.Want(1, 1);
    end;
}

codeunit 78644 "HLM E Starts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure StartedSession_Insert()
    var
        Result: Record "HLM Started Result";
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"HLM Started Writer");
        Result.Get(10);
        if (Result.Asks <> 1) or (Result.Runs <> 1) then
            Error('asks %1, runs %2', Result.Asks, Result.Runs);
    end;

    [Test]
    procedure StartedSession_InsertAfterTheTestsOwn()
    var
        R: Record "HLM Started";
        Result: Record "HLM Started Result";
        Id: Integer;
    begin
        R.No := 1;
        R.Insert();
        Commit();
        StartSession(Id, Codeunit::"HLM Started Writer");
        Result.Get(11);
        if Result.Runs <> 1 then
            Error('runs %1', Result.Runs);
    end;

    [Test]
    procedure StartedSessionInAnotherCompany_Insert()
    var
        Result: Record "HLM Started Result";
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"HLM Started Writer", 'NB Other Co');
        Result.Get(12);
        if (Result.Asks <> 1) or (Result.Runs <> 1) then
            Error('asks %1, runs %2', Result.Asks, Result.Runs);
    end;
}
