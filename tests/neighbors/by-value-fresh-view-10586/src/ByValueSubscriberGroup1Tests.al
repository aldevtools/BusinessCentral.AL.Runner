// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-events-in-al
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own objects 51220..51261 (BVM *), declared in ByValueSubscriberObjects.al
// Probe: a record handed by value to an event subscriber; this file holds a filter in filter group 1; it belongs to the session, so each test removes it.
// Measured on: BC 28.5 (standalone); the pull request CI proves 27.5 and 29.0.

codeunit 51256 "BVM Filter Group 1 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Pub: Codeunit "BVM Pub";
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
    procedure C21_FilterInGroup1_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.FilterGroup(1);
        Row.SetFilter(Amount, '<25');
        Row.FilterGroup(0);
        Observer.Observe('other variable', D.Other());
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Row.FilterGroup(1);
        Row.SetRange(Amount);
        Row.FilterGroup(0);
        Observer.Observe('other variable after removing', D.Other());
        Observer.Expect('other variable', 'g1={Amount: <25} n=2');
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g1={Amount: <25} grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=2 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=0:3 find=Yes:3 first=Yes:2 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} g1={Amount: <25} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=1 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('other variable after removing', 'g1={} n=4');
        Observer.Verify();
    end;

    [Test]
    procedure C21_FilterInGroup1_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
    begin
        Seed();
        Standard(Row);
        Row.FilterGroup(1);
        Row.SetFilter(Amount, '<25');
        Row.FilterGroup(0);
        Observer.Observe('other variable', D.Other());
        Pub.RaiseBase(Row, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Row.FilterGroup(1);
        Row.SetRange(Amount);
        Row.FilterGroup(0);
        Observer.Observe('other variable after removing', D.Other());
        Observer.Expect('other variable', 'g1={Amount: <25} n=2');
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} g1={Amount: <25} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=1 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=0:3 find=Yes:3 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} g1={Amount: <25} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=1 mark=Yes mo=No marked=1 total=12');
        Observer.Expect('other variable after removing', 'g1={} n=4');
        Observer.Verify();
    end;

}
