// Neighbor app of the cross-app order of table extension triggers with several extensions per app (al-vm
// ext_validate_order.rs, cross_app_order). App ids order XApp B before XApp D; XApp C depends on B and D; this app on A, B
// and C. Object ids order B (502xx) before C (503xx) before D (504xx) before this app (505xx), so the visit order B, D, C,
// this app differs from the id order. Each expected log is what BC gives in the cell named in the test's comment: corpus PR
// 1829 XRecMsTablesTests.al, or the probe of PR 10249 (corpus PR 1928, XRecExtOrderTests.al,
// identical on BC 27.5, 28.5 and 29.0). A test without a cell keeps main's answer.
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
        R."Entry No." := 2;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Log.Reset();
        R.Get(2);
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

    // Two extensions of XApp B whose name order is not their id order: id order within the app, apps in visit order. BC:

    // probe of PR 10249, XRecExtOrderTests.al cell NameRev :388.
    [Test]
    procedure NameOrder_IdOrderInApp()
    var
        R: Record "NB ETO NameOrder";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.BI;B2.BI;D1.BI;C1.BI;');
    end;

    // Four extensions in the test app next to one in XApp D and C: app by app. BC: probe of PR 10249, XRecExtOrderTests.al

    // cells ManyPerApp :345 (four per app) and ThreeAppsMain :126 (XApp D, C and the test app).
    [Test]
    procedure FourInApp_AppOrder()
    var
        R: Record "NB ETO FourInApp";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('D1.BI;C1.BI;M1.BI;M2.BI;M3.BI;M4.BI;');
    end;


    // Two extensions in each of XApp D and C only: D before C. BC: probe of PR 10249, XRecExtOrderTests.al cell TwoApps :40.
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

    // One extension in XApp B and C, two in XApp D and the test app: app by app. BC: probe of PR 10249, XRecExtOrderTests.al

    // cell Mixed :169.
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


    // Two extensions in each of XApp B, D and C. BC: probe of PR 10249, XRecExtOrderTests.al cell ThreeApps :83.
    [Test]
    procedure ThreeApps()
    var
        R: Record "NB ETO ThreeApps";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.BI;B2.BI;D1.BI;D2.BI;C1.BI;C2.BI;');
    end;


    // Two extensions in each of XApp D, C and the test app. BC: probe of PR 10249, XRecExtOrderTests.al cell ThreeAppsMain :126.
    [Test]
    procedure ThreeAppsMain()
    var
        R: Record "NB ETO ThreeAppsMain";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('D1.BI;D2.BI;C1.BI;C2.BI;M1.BI;M2.BI;');
    end;


    // Two extensions in each of XApp B, D and C, one in the test app. BC: probe of PR 10249, XRecExtOrderTests.al cell OneInMain :212.
    [Test]
    procedure OneInMain()
    var
        R: Record "NB ETO OneInMain";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.BI;B2.BI;D1.BI;D2.BI;C1.BI;C2.BI;M1.BI;');
    end;


    // Two per app, the ids of XApp B and D interleaved (B1 < D1 < B2 < D2, all above C). BC: probe of PR 10249, XRecExtOrderTests.al cell Interleaved :302.
    [Test]
    procedure Interleaved()
    var
        R: Record "NB ETO Interleaved";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.BI;B2.BI;D1.BI;D2.BI;C1.BI;C2.BI;M1.BI;M2.BI;');
    end;


    // One extension in each of XApp B, D and C, two in the test app, every one reading xRec. BC: probe of PR 10249, XRecExtOrderTests.al cell XOneEach :431, :459.
    [Test]
    procedure XOneEach()
    var
        R: Record "NB ETO XOneEach";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        R.Get(1);
        R.Delete(true);
        Check('B1.BI;D1.BI;C1.BI;M1.BI;M2.BI;B1.AI=CALLER;D1.AI=CALLER;C1.AI=CALLER;M1.AI=CALLER;M2.AI=CALLER;B1.AD=CALLER;D1.AD=CALLER;C1.AD=CALLER;M1.AD=CALLER;M2.AD=CALLER;');
    end;


    // One, two, one and three extensions, every one reading xRec. BC: probe of PR 10249, XRecExtOrderTests.al cell XMixed :485, :517.
    [Test]
    procedure XMixed()
    var
        R: Record "NB ETO XMixed";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        R.Get(1);
        R.Delete(true);
        Check('B1.BI;D1.BI;D2.BI;C1.BI;M1.BI;M2.BI;M3.BI;B1.AI=CALLER;D1.AI=CALLER;D2.AI=CALLER;C1.AI=CALLER;M1.AI=CALLER;M2.AI=CALLER;M3.AI=CALLER;B1.AD=CALLER;D1.AD=CALLER;D2.AD=CALLER;C1.AD=CALLER;M1.AD=CALLER;M2.AD=CALLER;M3.AD=CALLER;');
    end;


    // Two per app, only the first of the test app declares OnAfterInsert and OnAfterDelete. BC: probe of PR 10249, XRecExtOrderTests.al cell XOneDeclares :545, :564.
    [Test]
    procedure XOneDeclares()
    var
        R: Record "NB ETO XOneDeclares";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        R.Get(1);
        R.Delete(true);
        Check('M1.AI=CALLER;M1.AD=CALLER;');
    end;


    // Two per app, the first of each app also declaring OnInsert and OnDelete. BC: probe of PR 10249, XRecExtOrderTests.al cell XOnePerAppOnInsert :586, :624.
    [Test]
    procedure XOnePerAppOnIns()
    var
        R: Record "NB ETO XOnePerAppOnIns";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        R.Get(1);
        R.Delete(true);
        Check('B1.BI;B2.BI;D1.BI;D2.BI;C1.BI;C2.BI;M1.BI;M2.BI;B1.I;D1.I;C1.I;M1.I;B1.AI=CALLER;B2.AI=CALLER;D1.AI=CALLER;D2.AI=CALLER;C1.AI=CALLER;C2.AI=CALLER;M1.AI=CALLER;M2.AI=CALLER;B1.D;D1.D;C1.D;M1.D;B1.AD=CALLER;B2.AD=CALLER;D1.AD=CALLER;D2.AD=CALLER;C1.AD=CALLER;C2.AD=CALLER;M1.AD=CALLER;M2.AD=CALLER;');
    end;


    // Two extensions in each of XApp B, D and C, reading xRec. BC: probe of PR 10249, XRecExtOrderTests.al cell ThreeApps :83, :103.
    [Test]
    procedure XThreeApps()
    var
        R: Record "NB ETO XThreeApps";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        R.Get(1);
        R.Delete(true);
        Check('B1.BI;B2.BI;D1.BI;D2.BI;C1.BI;C2.BI;B1.AI=CALLER;B2.AI=CALLER;D1.AI=CALLER;D2.AI=CALLER;C1.AI=CALLER;C2.AI=CALLER;B1.AD=CALLER;B2.AD=CALLER;D1.AD=CALLER;D2.AD=CALLER;C1.AD=CALLER;C2.AD=CALLER;');
    end;


    // Two extensions in each of XApp D, C and the test app, reading xRec. BC: probe of PR 10249, XRecExtOrderTests.al cell ThreeAppsMain :126, :146.
    [Test]
    procedure XThreeAppsMain()
    var
        R: Record "NB ETO XThreeAppsMain";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        R.Get(1);
        R.Delete(true);
        Check('D1.BI;D2.BI;C1.BI;C2.BI;M1.BI;M2.BI;D1.AI=CALLER;D2.AI=CALLER;C1.AI=CALLER;C2.AI=CALLER;M1.AI=CALLER;M2.AI=CALLER;D1.AD=CALLER;D2.AD=CALLER;C1.AD=CALLER;C2.AD=CALLER;M1.AD=CALLER;M2.AD=CALLER;');
    end;


    // One extension in each of XApp B, D and C, four in the test app, reading xRec. BC: probe of PR 10249, XRecExtOrderTests.al cell ManyPerApp :345 (four in one app) and XOneEach :431.
    [Test]
    procedure XFourInMain()
    var
        R: Record "NB ETO XFourInMain";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        R.Get(1);
        R.Delete(true);
        Check('B1.BI;D1.BI;C1.BI;M1.BI;M2.BI;M3.BI;M4.BI;B1.AI=CALLER;D1.AI=CALLER;C1.AI=CALLER;M1.AI=CALLER;M2.AI=CALLER;M3.AI=CALLER;M4.AI=CALLER;B1.AD=CALLER;D1.AD=CALLER;C1.AD=CALLER;M1.AD=CALLER;M2.AD=CALLER;M3.AD=CALLER;M4.AD=CALLER;');
    end;


    // The same with two extensions of XApp B declaring OnInsert, reading xRec. OnInsert of two extensions of one app runs in id order on
    // this table of XApp A through the "beyond the measurement" clause of assumption same-app-table-ext-order-by-id (its cells' tables
    // are in their extensions' app), the other triggers in the cross-app order (probe of PR 10249, XOnePerAppOnInsert :586), so every
    // insert trigger's order is served and the xRec read is the caller's record (assumption xrec-insert-delete-call, part 1: any table
    // and apps once the order of the six triggers is served).
    [Test]
    procedure XRecSameAppOnInsert()
    var
        R: Record "NB ETO XRecOnIns";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.I;B2.I;B1.AI=CALLER;B2.AI=CALLER;D1.AI=CALLER;D2.AI=CALLER;C1.AI=CALLER;C2.AI=CALLER;M1.AI=CALLER;M2.AI=CALLER;');
    end;


    // Two extensions in each of XApp B, D and the test app, reading xRec. The test app depends on B and D, which do not depend on each
    // other: the fork of ThreeApps :83 (probe of PR 10249). Here id order equals app order, so the order is main's; the xRec read is the
    // caller's record (assumption xrec-insert-delete-call, part 1).
    [Test]
    procedure XBDMain()
    var
        R: Record "NB ETO XBDMain";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        R.Get(1);
        R.Delete(true);
        Check('B1.BI;B2.BI;D1.BI;D2.BI;M1.BI;M2.BI;B1.AI=CALLER;B2.AI=CALLER;D1.AI=CALLER;D2.AI=CALLER;M1.AI=CALLER;M2.AI=CALLER;B1.AD=CALLER;B2.AD=CALLER;D1.AD=CALLER;D2.AD=CALLER;M1.AD=CALLER;M2.AD=CALLER;');
    end;


    // Three extensions in each of XApp D and C, reading xRec: the order of TwoApps :40 (two apps, x= observed per line) with three per
    // app (ManyPerApp :345 runs four per app), probe of PR 10249; the xRec read is the caller's record (assumption
    // xrec-insert-delete-call, part 1).
    [Test]
    procedure XTwoApps()
    var
        R: Record "NB ETO XTwoApps";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        R.Get(1);
        R.Delete(true);
        Check('D1.BI;D2.BI;D3.BI;C1.BI;C2.BI;C3.BI;D1.AI=CALLER;D2.AI=CALLER;D3.AI=CALLER;C1.AI=CALLER;C2.AI=CALLER;C3.AI=CALLER;D1.AD=CALLER;D2.AD=CALLER;D3.AD=CALLER;C1.AD=CALLER;C2.AD=CALLER;C3.AD=CALLER;');
    end;

    // Five extensions placed as XApp B, D, C and the test app (review of PR 10249 r4, MED 2): two of XApp B hold code in OnInsert and
    // read xRec, one each of D, C and the test app declare OnInsert with an empty body. The B pair runs in id order on this table of
    // XApp A through the "beyond the measurement" clause of same-app-table-ext-order-by-id, and the pass carries that id.
    [Test]
    procedure XSameAppB()
    var
        R: Record "NB ETO XSameAppB";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Validate(Name, 'CALLER');
        R.Insert(true);
        Check('B1.I=CALLER;B2.I=CALLER;');
    end;

    local procedure Check(Expected: Text)
    begin
        if Log.Get() <> Expected then
            Error('Expected %1, got %2', Expected, Log.Get());
    end;
}
