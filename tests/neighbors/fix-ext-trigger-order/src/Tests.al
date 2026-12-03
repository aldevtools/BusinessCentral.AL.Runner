// Neighbor app of the cross-app order of table extension triggers with several extensions per app (al-vm
// ext_validate_order.rs, cross_app_order). App ids order XApp B before XApp D; XApp C depends on B and D; this app on A, B
// and C. Object ids order B (502xx) before C (503xx) before D (504xx) before this app (505xx), so the visit order B, D, C,
// this app differs from the id order. Each expected log is the order the head binary runs.
codeunit 50590 "NB ETO Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB ETO Log";

    // Two extensions in each of four apps placed as XApp B, D, C and the test app of corpus PR 1829 Many8, every one declaring OnBeforeInsert, OnAfterInsert and OnAfterDelete: app by app, id order within an app.
    [Test]
    procedure Many_Insert_AppOrder()
    var
        R: Record "NB ETO Many";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.BI;B2.BI;D1.BI;D2.BI;C1.BI;C2.BI;M1.BI;M2.BI;B1.AI;B2.AI;D1.AI;D2.AI;C1.AI;C2.AI;M1.AI;M2.AI;');
    end;

    // The same table, Delete(true): OnAfterDelete app by app.
    [Test]
    procedure Many_Delete_AppOrder()
    var
        R: Record "NB ETO Many";
    begin
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Log.Reset();
        R.Get(1);
        R.Delete(true);
        Check('B1.AD;B2.AD;D1.AD;D2.AD;C1.AD;C2.AD;M1.AD;M2.AD;');
    end;

    // OnInsert, which no cell measures with two extensions in one app: main's id order.
    [Test]
    procedure OnInsert_KeepsIdOrder()
    var
        R: Record "NB ETO OnIns";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.I;B2.I;C1.I;D1.I;M1.I;');
    end;

    // One extension of the test app does not declare the trigger: main's id order.
    [Test]
    procedure Partial_KeepsIdOrder()
    var
        R: Record "NB ETO Partial";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.BI;B2.BI;C1.BI;D1.BI;M1.BI;');
    end;

    // Two extensions of XApp B whose name order is not their id order: main's id order.
    [Test]
    procedure NameOrder_KeepsIdOrder()
    var
        R: Record "NB ETO NameOrder";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.BI;B2.BI;C1.BI;D1.BI;');
    end;

    // Four extensions in the test app: main's id order.
    [Test]
    procedure FourInApp_KeepsIdOrder()
    var
        R: Record "NB ETO FourInApp";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('C1.BI;D1.BI;M1.BI;M2.BI;M3.BI;M4.BI;');
    end;

    // Two extensions in each of XApp D and C only: D before C.
    [Test]
    procedure TwoApps_AppOrder()
    var
        R: Record "NB ETO TwoApps";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('D1.BI;D2.BI;C1.BI;C2.BI;');
    end;

    // One extension in XApp B and C, two in XApp D and the test app: app by app.
    [Test]
    procedure Mixed_AppOrder()
    var
        R: Record "NB ETO Mixed";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.BI;D1.BI;D2.BI;C1.BI;M1.BI;M2.BI;');
    end;

    // The Many8 layout whose OnAfterInsert reads xRec: served xRec in app order.
    [Test]
    procedure XRec_AppOrder()
    var
        R: Record "NB ETO XRec";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.AI=CALLER;B2.AI=CALLER;D1.AI=CALLER;D2.AI=CALLER;C1.AI=CALLER;C2.AI=CALLER;M1.AI=CALLER;M2.AI=CALLER;');
    end;

    // The same with two extensions of XApp B declaring OnInsert, whose order no cell measures: the xRec read stays refused.
    [Test]
    procedure XRecUnservedOrder_StaysRefused()
    var
        R: Record "NB ETO XRecOnIns";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.I;B2.I;B1.AI=CALLER;B2.AI=CALLER;D1.AI=CALLER;D2.AI=CALLER;C1.AI=CALLER;C2.AI=CALLER;M1.AI=CALLER;M2.AI=CALLER;');
    end;

    // Two extensions in each of XApp B and D, whose id order is the app order: no change, no flag.
    [Test]
    procedure SameOrder_IdOrderIsAppOrder()
    var
        R: Record "NB ETO SameOrder";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.BI;B2.BI;D1.BI;D2.BI;');
    end;

    local procedure Check(Expected: Text)
    begin
        if Log.Get() <> Expected then
            Error('Expected %1, got %2', Expected, Log.Get());
    end;
}
