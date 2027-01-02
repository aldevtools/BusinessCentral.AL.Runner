// The first codeunit asks the setup of two tables; a later codeunit of the same session writes them again. The tables are:
// "Off Then On": the first ask answers off, a new ask would answer on. "On Then Off": the other way round.
// "Ask Fails": the ask in the first codeunit raises. "First Later": the first codeunit does not write it.
// "Temp Only": the first codeunit writes only a temporary record of it.
table 78630 "HLM Off Then On" { fields { field(1; No; Integer) { } field(2; V; Integer) { } } keys { key(PK; No) { } } }
table 78631 "HLM On Then Off" { fields { field(1; No; Integer) { } field(2; V; Integer) { } } keys { key(PK; No) { } } }
table 78632 "HLM Ask Fails" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 78633 "HLM First Later" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 78634 "HLM Temp Only" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
// "Rolled Back": asked first in a codeunit whose work is rolled back. "Bind Between": asked in the first codeunit, written again
// after a manual subscriber of the setup event was bound.
table 78635 "HLM Rolled Back" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 78636 "HLM Bind Between" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }

codeunit 78637 "HLM Bound Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", GetDatabaseTableTriggerSetup, '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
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

// Main's answers, kept: what BC keeps of an ask that is rolled back, or past a bind, is not measured.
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
        On: Boolean;
    begin
        if (TableId < 78630) or (TableId > 78636) then
            exit;
        State.Asked();
        On := State.IsLate();
        if TableId = Database::"HLM On Then Off" then
            On := not On;
        if (TableId = Database::"HLM Ask Fails") and not State.IsLate() then
            Error('the ask fails');
        OnDatabaseInsert := On;
        OnDatabaseModify := On;
        OnDatabaseDelete := On;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", OnDatabaseInsert, '', false, false)]
    local procedure Inserted(RecRef: RecordRef) begin Count(RecRef); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", OnDatabaseModify, '', false, false)]
    local procedure Modified(RecRef: RecordRef) begin Count(RecRef); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", OnDatabaseDelete, '', false, false)]
    local procedure Deleted(RecRef: RecordRef) begin Count(RecRef); end;

    local procedure Count(RecRef: RecordRef)
    var
        State: Codeunit "HLM State";
    begin
        if RecRef.Number in [78630 .. 78636] then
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
        OffOn: Record "HLM Off Then On";
        OnOff: Record "HLM On Then Off";
        TempRow: Record "HLM Temp Only" temporary;
        Between: Record "HLM Bind Between";
        State: Codeunit "HLM State";
    begin
        // First: an answer got before a rollback does not move on.
        asserterror FailingAsk();
        State.Reset();
        OffOn.Insert();
        OnOff.Insert();
        TempRow.Insert();
        Between.Insert();
        State.Want(3, 1);
        Commit();
        State.SetLate();
    end;

    local procedure FailingAsk()
    var
        Fails: Record "HLM Ask Fails";
    begin
        Fails.Insert();
    end;
}

codeunit 78641 "HLM B Later"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure OffThenOn_InsertModify()
    var
        R: Record "HLM Off Then On";
        State: Codeunit "HLM State";
    begin
        State.Reset();
        R.No := 1;
        R.Insert();
        R.V := 1;
        R.Modify();
        State.Want(0, 0);
    end;

    [Test]
    procedure OnThenOff_InsertDeleteByRecordRef()
    var
        R: Record "HLM On Then Off";
        RecRef: RecordRef;
        State: Codeunit "HLM State";
    begin
        State.Reset();
        R.No := 1;
        RecRef.GetTable(R);
        RecRef.Insert();
        RecRef.Delete();
        State.Want(0, 2);
    end;

    [Test]
    procedure FirstLater_Insert()
    var
        R: Record "HLM First Later";
        State: Codeunit "HLM State";
    begin
        State.Reset();
        R.Insert();
        State.Want(1, 1);
    end;

    // Main's answer, kept: what a failed ask leaves for a later codeunit is not measured.
    [Test]
    procedure AskFailed_Insert()
    var
        R: Record "HLM Ask Fails";
        State: Codeunit "HLM State";
    begin
        State.Reset();
        R.Insert();
        State.Want(1, 1);
    end;

    [Test]
    procedure TempOnly_Insert()
    var
        R: Record "HLM Temp Only";
        State: Codeunit "HLM State";
    begin
        State.Reset();
        R.Insert();
        State.Want(1, 1);
    end;
}
