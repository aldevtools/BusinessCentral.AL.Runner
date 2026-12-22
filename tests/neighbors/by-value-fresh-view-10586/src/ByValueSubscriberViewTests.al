// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-events-in-al
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own objects 51220..51261 (BVM *), declared in ByValueSubscriberObjects.al
// Probe: a record handed by value to an event subscriber; this file holds the cells where the subscriber sees a fresh view on the by-value copy.
// Measured on: BC 28.5 (standalone); the pull request CI proves 27.5 and 29.0.

codeunit 51249 "BVM Fresh View Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Pub: Codeunit "BVM Pub";
        PubSingle: Codeunit "BVM Pub Single";
        PubProps: Codeunit "BVM Pub Props";
        Kinds: Codeunit "BVM Pub Kinds";
        Log: Codeunit "BVM Log";
        D: Codeunit "BVM Describe";

    // Rows 1 (C-NAME, Open, 30), 2 (B-NAME, Posted, 20), 3 (A-NAME, Open, 10), 4 (D-NAME, Posted, 40).
    local procedure Seed()
    var
        Row: Record "BVM Row";
        Entry: Record "BVM Entry";
    begin
        Log.Reset();
        Row.DeleteAll();
        Entry.DeleteAll();
        AddRow(1, 'C-NAME', Row.Status::Open, 30);
        AddRow(2, 'B-NAME', Row.Status::Posted, 20);
        AddRow(3, 'A-NAME', Row.Status::Open, 10);
        AddRow(4, 'D-NAME', Row.Status::Posted, 40);
        AddEntry(1, 3, DMY2Date(1, 1, 2020), 5);
        AddEntry(2, 3, DMY2Date(2, 1, 2020), 7);
    end;

    local procedure AddRow(Id: Integer; Name: Text[20]; Status: Option; Amount: Decimal)
    var
        Row: Record "BVM Row";
    begin
        Row.Id := Id;
        Row.Name := Name;
        Row.Status := Status;
        Row.Amount := Amount;
        Row.Insert();
    end;

    local procedure AddEntry(No: Integer; RowId: Integer; Day: Date; Qty: Decimal)
    var
        Entry: Record "BVM Entry";
    begin
        Entry."Entry No." := No;
        Entry."Row Id" := RowId;
        Entry.Day := Day;
        Entry.Qty := Qty;
        Entry.Insert();
    end;

    // The caller's view: Status = Open, key Name, on row 3 (A-NAME), which is marked.
    local procedure Standard(var Row: Record "BVM Row")
    begin
        Row.SetRange(Status, Row.Status::Open);
        Row.SetCurrentKey(Name);
        Row.FindFirst();
        Row.Mark(true);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnFromTest(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnFromTestVar(var R: Record "BVM Row")
    begin
    end;

    [Test]
    procedure C00_Base_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C00_Base_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseBase(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C06_GlobalVarAccess_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseGlobalVar(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C07_Isolated_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Commit();
        Pub.RaiseIsolated(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C08_Business_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseBusiness(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C09_CommitBehavior_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseCommit(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C01_PubSingleInstance_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        PubSingle.RaiseSingle(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C02_SubSingleInstance_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Kinds.RaiseSubSingle(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C03_SubManualBound_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
        Manual: Codeunit "BVM Sub Manual";
    begin
        Seed();
        Standard(Row);
        BindSubscription(Manual);
        Kinds.RaiseSubManual(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C04_PubProperties_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        PubProps.RaiseProps(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C04_SubProperties_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Kinds.RaiseSubProps(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C05_IncludeSender_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseSender(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C08_PublicEvent_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaisePublic(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C08_InternalEvent_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseInternal(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C08_PublicBusiness_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaisePublicBusiness(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C10_OnRun_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        if true then
            Log.SetMode('var');
        Codeunit.Run(Codeunit::"BVM Runner", Row);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C10_TryFunction_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        if not Pub.TryRaise(Row, false) then
            Observer.ObserveError('raise');
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C10_TryFunction_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        if not Pub.TryRaise(Row, true) then
            Observer.ObserveError('raise');
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C10_FromTestProcedure_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        OnFromTestVar(Row);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C11_PublisherGlobal_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
        After: Text;
    begin
        Seed();
        After := Pub.RaiseGlobal(true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', After);
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C11_FunctionResult_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Pub.RaiseResultVar();
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Verify();
    end;

    [Test]
    procedure C12_ValueParameter_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseFromValue(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C12_ValueParameter_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseFromValue(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C12_TwoValueHops_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseFromTwoValues(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C12_TwoValueHops_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseFromTwoValues(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C14_FlowFilter_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.SetRange("Day Filter", DMY2Date(1, 1, 2020));
        Row.FindFirst();
        Pub.RaiseBase(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open, Day Filter: 01/01/20} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open),Day Filter=FILTER(2020-01-01)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=5 copied={Status: Open, Day Filter: 01/01/20}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open, Day Filter: 01/01/20} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open),Day Filter=FILTER(2020-01-01)) n=2 mark=Yes mo=No marked=1 total=5');
        Observer.Verify();
    end;

    [Test]
    procedure C15_StandsInGroup2_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.FilterGroup(2);
        Row.SetFilter(Amount, '>5');
        Pub.RaiseBase(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} g2={Amount: >5} grp=2 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Amount=FILTER(>5)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open, Amount: >5}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} g2={Status: Open, Amount: >5} grp=2 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open),Amount=FILTER(>5)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C15_StandsInGroup4_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.FilterGroup(4);
        Row.SetFilter(Amount, '>5');
        Pub.RaiseBase(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} g4={Amount: >5} grp=4 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Amount=FILTER(>5)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open, Amount: >5}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} g4={Status: Open, Amount: >5} grp=4 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open),Amount=FILTER(>5)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C15_StandsInGroup7_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.FilterGroup(7);
        Row.SetFilter(Amount, '>5');
        Pub.RaiseBase(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} g7={Amount: >5} grp=7 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Amount=FILTER(>5)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open, Amount: >5}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} g7={Status: Open, Amount: >5} grp=7 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open),Amount=FILTER(>5)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C16_ReadIsolation_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.ReadIsolation := IsolationLevel::UpdLock;
        Row.FindFirst();
        Pub.RaiseBase(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=UpdLock row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=UpdLock row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C17_ChangeCompanyOwn_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Observer.Observe('changed', Format(Row.ChangeCompany(CompanyName())));
        Pub.RaiseBase(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('changed', 'Yes');
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C19_SkipFlags_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Kinds.RaiseSubSkip(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C21_FilterInGroup7_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.FilterGroup(7);
        Row.SetFilter(Amount, '<25');
        Row.FilterGroup(0);
        Pub.RaiseBase(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} g7={Amount: <25} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=1 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=0:3 find=Yes:3 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} g7={Amount: <25} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=1 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C21_AscendingFalse_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.Ascending(false);
        Row.FindFirst();
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=1/C-NAME/Open/30 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:2 find=Yes:2 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=1/C-NAME/Open/30 g0={Status: Open} grp=0 key=Name asc=No view=VERSION(1) SORTING(Name) ORDER(Descending) WHERE(Status=FILTER(Open)) n=2 mark=No mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C21_AscendingFalse_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.Ascending(false);
        Row.FindFirst();
        Pub.RaiseBase(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=1/C-NAME/Open/30 g0={Status: Open} grp=0 key=Name asc=No view=VERSION(1) SORTING(Name) ORDER(Descending) WHERE(Status=FILTER(Open)) n=2 mark=No mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:3 find=Yes:3 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=No view=VERSION(1) SORTING(Name) ORDER(Descending) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C21_SetViewDescending_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.SetView('SORTING(Name) ORDER(Descending) WHERE(Status=FILTER(Open))');
        Row.FindFirst();
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=1/C-NAME/Open/30 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:2 find=Yes:2 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=1/C-NAME/Open/30 g0={Status: Open} grp=0 key=Name asc=No view=VERSION(1) SORTING(Name) ORDER(Descending) WHERE(Status=FILTER(Open)) n=2 mark=No mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C21_SetViewDescending_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.SetView('SORTING(Name) ORDER(Descending) WHERE(Status=FILTER(Open))');
        Row.FindFirst();
        Pub.RaiseBase(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=1/C-NAME/Open/30 g0={Status: Open} grp=0 key=Name asc=No view=VERSION(1) SORTING(Name) ORDER(Descending) WHERE(Status=FILTER(Open)) n=2 mark=No mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:3 find=Yes:3 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=No view=VERSION(1) SORTING(Name) ORDER(Descending) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C19_Element_ModifyVar()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Log.SetMode('modify var');
        Row.Amount += 1;
        Row.Modify(true);
        Log.SetMode('');
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/11 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/11 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C03_SubManualUnbound_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Kinds.RaiseSubManual(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', '(not called)');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C03_UnboundManualBesideAutomatic_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Kinds.RaiseMixed(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('manual', Log.Take('manual'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('manual', '(not called)');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C03_SubManualUnboundAgain_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
        Manual: Codeunit "BVM Sub Manual";
    begin
        Seed();
        Standard(Row);
        BindSubscription(Manual);
        UnbindSubscription(Manual);
        Kinds.RaiseSubManual(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', '(not called)');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C03_SubManualUnbound_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Kinds.RaiseSubManual(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', '(not called)');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C03_UnboundManualBesideAutomatic_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Kinds.RaiseMixed(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('manual', Log.Take('manual'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('manual', '(not called)');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C03_SubManualUnboundAgain_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
        Manual: Codeunit "BVM Sub Manual";
    begin
        Seed();
        Standard(Row);
        BindSubscription(Manual);
        UnbindSubscription(Manual);
        Kinds.RaiseSubManual(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', '(not called)');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C06_GlobalVarAccess_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseGlobalVar(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C07_Isolated_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Commit();
        Pub.RaiseIsolated(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C08_Business_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseBusiness(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C09_CommitBehavior_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseCommit(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C01_PubSingleInstance_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        PubSingle.RaiseSingle(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C02_SubSingleInstance_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Kinds.RaiseSubSingle(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C03_SubManualBound_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
        Manual: Codeunit "BVM Sub Manual";
    begin
        Seed();
        Standard(Row);
        BindSubscription(Manual);
        Kinds.RaiseSubManual(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C04_PubProperties_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        PubProps.RaiseProps(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C04_SubProperties_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Kinds.RaiseSubProps(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C05_IncludeSender_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseSender(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C08_PublicEvent_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaisePublic(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C08_InternalEvent_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseInternal(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C08_PublicBusiness_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaisePublicBusiness(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C08_VarPublisher_ByValueSubscriber()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Pub.RaiseVarPub(Row);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C10_OnRun_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        if false then
            Log.SetMode('var');
        Codeunit.Run(Codeunit::"BVM Runner", Row);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C10_FromTestProcedure_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        OnFromTest(Row);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C11_PublisherGlobal_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
        After: Text;
    begin
        Seed();
        After := Pub.RaiseGlobal(false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', After);
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C11_FunctionResult_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Pub.RaiseResult();
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Verify();
    end;

    [Test]
    procedure C14_FlowFilter_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.SetRange("Day Filter", DMY2Date(1, 1, 2020));
        Row.FindFirst();
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open, Day Filter: 01/01/20} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open),Day Filter=FILTER(2020-01-01)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C15_StandsInGroup2_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.FilterGroup(2);
        Row.SetFilter(Amount, '>5');
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} g2={Amount: >5} grp=2 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Amount=FILTER(>5)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C15_StandsInGroup4_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.FilterGroup(4);
        Row.SetFilter(Amount, '>5');
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} g4={Amount: >5} grp=4 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Amount=FILTER(>5)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C15_StandsInGroup7_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.FilterGroup(7);
        Row.SetFilter(Amount, '>5');
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} g7={Amount: >5} grp=7 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Amount=FILTER(>5)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C16_ReadIsolation_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.ReadIsolation := IsolationLevel::UpdLock;
        Row.FindFirst();
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=UpdLock row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C17_ChangeCompanyOwn_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Observer.Observe('changed', Format(Row.ChangeCompany(CompanyName())));
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('changed', 'Yes');
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C19_SkipFlags_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Kinds.RaiseSubSkip(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C21_FilterInGroup7_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.FilterGroup(7);
        Row.SetFilter(Amount, '<25');
        Row.FilterGroup(0);
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} g7={Amount: <25} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=1 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C19_Element_Validate()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Log.SetMode('validate');
        Row.Validate(Name, 'Z');
        Log.SetMode('');
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('xrec', Log.Take('xrec'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/Z/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('xrec', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/Z/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C19_Element_Insert()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Log.SetMode('insert');
        Row.Id := 8;
        Row.Insert(true);
        Log.SetMode('');
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=8/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=5 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=0:8 find=Yes:8 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=8/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=3 mark=No mo=No marked=1 total=0');
        Observer.Verify();
    end;

}
