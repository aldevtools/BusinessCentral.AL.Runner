// Main's answers, kept: what BC keeps of an ask that is rolled back, past a bind, or made by a write in another company is
// not measured.
// "Rolled Back": asked first in a codeunit whose work is rolled back. "Bind Between": asked in the first codeunit, written
// again after a manual subscriber of the setup event was bound. "Other Company": asked in the first codeunit by a write
// through ChangeCompany, written again in the session's company. Apart from `held-login-marks`, whose tests fail on main
// and then stop the later codeunits of its run.
table 78635 "HLM Rolled Back" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 78636 "HLM Bind Between" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 78637 "HLM Other Company" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }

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
        if (TableId < 78635) or (TableId > 78637) then
            exit;
        State.Asked();
        OnDatabaseInsert := State.IsLate();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", OnDatabaseInsert, '', false, false)]
    local procedure Inserted(RecRef: RecordRef)
    var
        State: Codeunit "HLM State";
    begin
        if RecRef.Number in [78635 .. 78637] then
            State.Raised();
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
        Company: Record Company;
        State: Codeunit "HLM State";
    begin
        State.Reset();
        Between.Insert();
        State.Want(1, 0);
        Company.Name := 'HLM OTHER';
        Company.Insert();
        Other.ChangeCompany(Company.Name);
        Other.Insert();
        State.Want(2, 0);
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
