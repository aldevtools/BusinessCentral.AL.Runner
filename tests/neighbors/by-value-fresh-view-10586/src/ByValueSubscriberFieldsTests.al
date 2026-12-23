// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-events-in-al
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own objects 51220..51261 (BVM *), declared in ByValueSubscriberObjects.al
// Probe: a record handed by value to an event subscriber; this file holds loaded fields, FlowField values and the SetAutoCalcFields setting.
// Measured on: BC 28.5 (standalone); the pull request CI proves 27.5 and 29.0.

codeunit 51253 "BVM Loaded Field Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Pub: Codeunit "BVM Pub";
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

    [Test]
    procedure C16_LoadFields_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.SetLoadFields(Name);
        Row.FindFirst();
        Pub.RaiseBase(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesNo iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C16_AutoCalcFields_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.SetAutoCalcFields(Total);
        Row.FindFirst();
        Pub.RaiseBase(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=12 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C16_AutoCalcSetting_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.SetAutoCalcFields(Total);
        Row.FindFirst();
        Kinds.RaiseSetting(Row, true);
        Observer.Observe('setting', Log.Take('setting'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('setting', 'get=Yes:12 findfirst=Yes:12 findset=Yes:12 find=Yes:12');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Id: 3} grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) WHERE(Id=FILTER(3)) n=1 mark=No mo=No marked=0 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C16_LoadFields_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.SetLoadFields(Name);
        Row.FindFirst();
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesNo iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesNo iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C16_AutoCalcFields_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.SetAutoCalcFields(Total);
        Row.FindFirst();
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=12');
        Observer.Expect('reads', 'next=1:4 find=Yes:4 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C16_AutoCalcSetting_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.SetAutoCalcFields(Total);
        Row.FindFirst();
        Kinds.RaiseSetting(Row, false);
        Observer.Observe('setting', Log.Take('setting'));
        Observer.Observe('caller', D.State(Row));
        Observer.Expect('setting', 'get=Yes:0 findfirst=Yes:0 findset=Yes:0 find=Yes:0');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

}
