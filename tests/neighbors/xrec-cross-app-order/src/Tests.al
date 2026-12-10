// Neighbors of the cross-app visit order of extension triggers: two apps P and Q that do not depend on each other extend one
// table of app T. P has the smaller app id and the later publisher name, Q the larger id and the earlier name. The order BC
// visits them is ascending app id (corpus:"LT XRM Apps Tests"/Insert_True_XAOrder_SixApps: M;B;D;C;L;F, the publisher order
// would give B;D;C;L;M;F; corpus:"LT TT Subscriber Order Tests"/SubscriberOrder_CompanyOnAfterModifyEvent_TwoTopLevelApps).
codeunit 50800 "NB XCO Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB XCO Log";

    // Record.Validate: the extensions' OnBeforeValidate and OnAfterValidate run app by app.
    [Test]
    procedure Validate_AppIdOrder()
    var
        Line: Record "NB XCO Line";
    begin
        Line.DeleteAll();
        Line.Init();
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Validate(Qty, 5);
        Check('P.BV;Q.BV;P.AV;Q.AV;');
    end;

    // Insert(true): OnBeforeInsert of one extension per app.
    [Test]
    procedure Insert_AppIdOrder()
    var
        Line: Record "NB XCO Line";
    begin
        Line.DeleteAll();
        Line.Init();
        Line."Line No." := 2;
        Log.Reset();
        Line.Insert(true);
        Check('P.BI;Q.BI;');
    end;

    // Delete(true): OnAfterDelete of one extension per app.
    [Test]
    procedure Delete_AppIdOrder()
    var
        Line: Record "NB XCO Line";
    begin
        Line.DeleteAll();
        Line.Init();
        Line."Line No." := 3;
        Line.Insert(false);
        Log.Reset();
        Line.Delete(true);
        Check('P.AD;Q.AD;');
    end;

    local procedure Check(Expected: Text)
    begin
        if Log.Taken() <> Expected then
            Error('log %1, expected %2', Log.Taken(), Expected);
    end;
}
