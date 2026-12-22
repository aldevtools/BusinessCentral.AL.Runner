// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-events-in-al
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own objects 51220..51261 (BVM *), declared in ByValueSubscriberObjects.al
// Probe: a record handed by value to an event subscriber; this file holds a temporary record handed by value to a temporary parameter.
// Measured on: BC 28.5 (standalone); the pull request CI proves 27.5 and 29.0.

codeunit 51251 "BVM Temporary Tests"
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

    local procedure FillTemp(var TempRow: Record "BVM Row" temporary)
    var
        Row: Record "BVM Row";
    begin
        Row.FindSet();
        repeat
            TempRow := Row;
            TempRow.Insert();
        until Row.Next() = 0;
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
    procedure C13_Temporary_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
        TempRow: Record "BVM Row" temporary;
    begin
        Seed();
        FillTemp(TempRow);
        Standard(TempRow);
        Pub.RaiseTemp(TempRow, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('sub change', Log.Take('change'));
        Observer.Observe('caller', D.State(TempRow));
        Observer.Observe('caller rows', D.Rows(TempRow));
        Observer.Observe('table rows', Format(Row.Count()));
        Observer.Expect('sub', 'temp=Yes co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=0 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=0:3 find=No:3 first=No:3 get3=No total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('sub change', 'before=0 after=1');
        Observer.Expect('caller', 'temp=Yes co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('caller rows', '1/C-NAME/30 2/B-NAME/20 3/A-NAME/10 4/D-NAME/40 ');
        Observer.Expect('table rows', '4');
        Observer.Verify();
    end;

    [Test]
    procedure C13_Temporary_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
        TempRow: Record "BVM Row" temporary;
    begin
        Seed();
        FillTemp(TempRow);
        Standard(TempRow);
        Pub.RaiseTemp(TempRow, true);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('sub change', Log.Take('change'));
        Observer.Observe('caller', D.State(TempRow));
        Observer.Observe('caller rows', D.Rows(TempRow));
        Observer.Observe('table rows', Format(Row.Count()));
        Observer.Expect('sub', 'temp=Yes co=session loaded=YesYes iso=Default row=3/A-NAME/Open/10 g0={Status: Open} grp=0 key=Name asc=Yes view=VERSION(1) SORTING(Name) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Expect('reads', 'next=1:1 find=Yes:1 first=Yes:3 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('sub change', 'before=4 after=4');
        Observer.Expect('caller', 'temp=Yes co=session loaded=YesYes iso=Default row=9/NEW/Open/0 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('caller rows', '1/C-NAME/30 2/B-NAME/999 3/A-NAME/10 9/NEW/0 ');
        Observer.Expect('table rows', '4');
        Observer.Verify();
    end;

}
