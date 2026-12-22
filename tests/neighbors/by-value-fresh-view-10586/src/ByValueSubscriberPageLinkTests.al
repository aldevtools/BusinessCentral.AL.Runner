// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-events-in-al
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own objects 51220..51261 (BVM *), declared in ByValueSubscriberObjects.al
// Probe: a record handed by value to an event subscriber; this file holds the record of a page opened through RunPageLink or SubPageLink.
// Measured on: BC 28.5 (standalone); the pull request CI proves 27.5 and 29.0.

codeunit 51254 "BVM Page Link Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "BVM Log";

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

    [Test]
    procedure C18_SubPageLink_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
        Head: Record "BVM Head";
        Heads: TestPage "BVM Heads";
    begin
        Seed();
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Kind := Head.Kind::Open;
        Head.Insert();
        Heads.OpenView();
        Heads.Part.RaiseValue.Invoke();
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', Log.Take('caller'));
        Observer.Expect('sub', 'temp=No co=session loaded=YesNo iso=Default row=1/C-NAME/Open/30 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:2 find=Yes:2 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesNo iso=Default row=1/C-NAME/Open/30 g4={Status: Open} grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=2 mark=No mo=No marked=0 total=0');
        Observer.Verify();
    end;

    [Test]
    procedure C18_RunPageLink_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
        Head: Record "BVM Head";
        Heads: TestPage "BVM Heads";
        Lines: TestPage "BVM Lines";
    begin
        Seed();
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Kind := Head.Kind::Open;
        Head.Insert();
        Heads.OpenView();
        Lines.Trap();
        Heads.Lines.Invoke();
        Lines.RaiseVarAction.Invoke();
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', Log.Take('caller'));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=1/C-NAME/Open/30 g0={Status: Open} grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) WHERE(Status=FILTER(Open)) n=2 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:3 find=Yes:3 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C18_SubPageLink_Var()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
        Head: Record "BVM Head";
        Heads: TestPage "BVM Heads";
    begin
        Seed();
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Kind := Head.Kind::Open;
        Head.Insert();
        Heads.OpenView();
        Heads.Part.RaiseVarAction.Invoke();
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', Log.Take('caller'));
        Observer.Expect('sub', 'temp=No co=session loaded=YesNo iso=Default row=1/C-NAME/Open/30 g4={Status: Open} grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=2 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:3 find=Yes:3 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=3/SUB/Open/10 g0={Status: Open} g4={Status: Open} grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) WHERE(Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=12');
        Observer.Verify();
    end;

    [Test]
    procedure C18_RunPageLink_ByValue()
    var
        Row: Record "BVM Row";
        Observer: Codeunit "Probe Observer";
        Head: Record "BVM Head";
        Heads: TestPage "BVM Heads";
        Lines: TestPage "BVM Lines";
    begin
        Seed();
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Kind := Head.Kind::Open;
        Head.Insert();
        Heads.OpenView();
        Lines.Trap();
        Heads.Lines.Invoke();
        Lines.RaiseValue.Invoke();
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', Log.Take('caller'));
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=1/C-NAME/Open/30 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=4 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=1:2 find=Yes:2 first=Yes:1 get3=Yes total=0 loaded=Yes calc=12 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=session loaded=YesYes iso=Default row=1/C-NAME/Open/30 g0={Status: Open} grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) WHERE(Status=FILTER(Open)) n=2 mark=No mo=No marked=0 total=0');
        Observer.Verify();
    end;

}
