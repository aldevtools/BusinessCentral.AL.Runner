// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-events-in-al
// Fixtures used: Probe Observer (69160); XApp A tables "XA XSD SubA", "XA XSD SubAM", "XA XSD SubAB", "XA XSD SubABM"
//   (78360-78363), their extensions in XApp A (78364-78367), XApp B (78358, 78359) and this app (78354, 78355,
//   XRecSameDepSubObjects.al), the subscriber codeunits "XA XSD Sub Subs" (78369), "XB XSD Sub Subs" (78357) and
//   "LT XSD Sub Subs" (78353), the log "XA XSD Sub Log" (78368)
// Probe (al-runner issue 6924): XRecSameDepTests.al with subscribers of the table events in XApp A (the table's app), XApp B
//   and the main app: what Rec, xRec and RunTrigger hold in the subscribers and in the triggers, and in which order
//   subscribers and triggers run. Placements of the extensions as in XRecSameDepTests.al: A alone (SubA), A and main (SubAM),
//   A and B (SubAB), A, B and main (SubABM). Each OnBefore subscriber writes Rec.Serial (A + 10000, B + 30000, main + 70000),
//   each OnBefore trigger writes Serial (A + 500, B + 100, main + 400). The subscriber codeunits of B and the main app have
//   lower object ids than XApp A's.
// Calls per table: Insert(true) and Insert(false) after Init, a field set, Validate(Name), SetRange(Name) and
//   SetCurrentKey(Name); Modify, Delete (true and false) and Rename(5) after Get, Validate(Name), a field change,
//   SetRange(Name) and SetCurrentKey(Name); Validate(Name) after Get, a field change, SetRange(Serial) and SetCurrentKey(Name);
//   DeleteAll and ModifyAll(Name, 'Z') (true and false) of two rows with SetFilter("Entry No.") and SetCurrentKey(Name).
// Facts (BC 27.5, 28.5 and 29.0 gave the same values):
//   Order: the OnBefore event subscribers; the OnBefore triggers of the extensions; the table's trigger; the On triggers of
//   the extensions; the OnAfter triggers of the extensions; the OnAfter event subscribers. Subscribers run in the order
//   XApp A, XApp B, the main app, and so do the extensions, although B's and the main app's object ids are lower than A's.
//   Validate: OnBeforeValidateEvent subscribers, the extensions' OnBeforeValidate, the table's OnValidate, the extensions'
//   OnAfterValidate, OnAfterValidateEvent subscribers; CurrFieldNo is 0.
//   RunTrigger false (Insert, Modify, Delete, DeleteAll, ModifyAll): the subscribers run with RunTrigger = false, no trigger
//   runs. DeleteAll(false) and ModifyAll(false) call the subscribers once per row (row 1, then row 2); their writes are stored.
//   Rec in a subscriber: the caller's record with its filters and current key (ModifyAll: per row, the new value, the
//   caller's filter, current key "Entry No."). A write to Rec in an OnBefore subscriber is seen by the later subscribers and
//   triggers, stored, and seen in the caller's record after the call (Insert, Modify, Delete, Rename, Validate).
//   xRec in the triggers and in the subscribers' xRec parameter (Modify, Rename, Validate): as in XRecSameDepTests.al; the
//   OnBefore subscribers' writes never reach xRec.
// Not measured: an extension or subscriber in a Microsoft app; subscribers with a field name other than Name or no field
//   name on the validate events; a subscriber that raises an error.
// BC versions: 27, 28, 29

codeunit 78356 "LT XSD Sub Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA XSD Sub Log";

    local procedure ObserveLog(var Observer: Codeunit "Probe Observer")
    var
        i: Integer;
    begin
        Observer.Observe('lines', Format(Log.Count()));
        for i := 1 to Log.Count() do
            Observer.Observe('l' + Format(i), Log.Line(i));
    end;

    local procedure SeedSubA(EntryNo: Integer; NewSerial: Integer; NewName: Text[30])
    var
        Row: Record "XA XSD SubA";
    begin
        Row."Entry No." := EntryNo;
        Row.Serial := NewSerial;
        Row.Name := NewName;
        Row.Insert(false);
    end;

    local procedure SeedSubAM(EntryNo: Integer; NewSerial: Integer; NewName: Text[30])
    var
        Row: Record "XA XSD SubAM";
    begin
        Row."Entry No." := EntryNo;
        Row.Serial := NewSerial;
        Row.Name := NewName;
        Row.Insert(false);
    end;

    local procedure SeedSubAB(EntryNo: Integer; NewSerial: Integer; NewName: Text[30])
    var
        Row: Record "XA XSD SubAB";
    begin
        Row."Entry No." := EntryNo;
        Row.Serial := NewSerial;
        Row.Name := NewName;
        Row.Insert(false);
    end;

    local procedure SeedSubABM(EntryNo: Integer; NewSerial: Integer; NewName: Text[30])
    var
        Row: Record "XA XSD SubABM";
    begin
        Row."Entry No." := EntryNo;
        Row.Serial := NewSerial;
        Row.Name := NewName;
        Row.Insert(false);
    end;

    [Test]
    procedure SubA_Insert_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubA";
        Stored: Record "XA XSD SubA";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row.Init();
        Row."Entry No." := 1;
        Row.Serial := 10;
        Row.Validate(Name, 'NEW');
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Insert(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '10');
        Observer.Expect('l1', 'SA.BIE r=1/10/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l2', 'SB.BIE r=1/10010/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l3', 'SM.BIE r=1/40010/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l4', 'A.BI r=1/110010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'T.I r=1/110510/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'A.I r=1/110510/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'A.AI r=1/110510/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l8', 'SA.AIE r=1/110510/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l9', 'SB.AIE r=1/110510/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l10', 'SM.AIE r=1/110510/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('after', '1/110510/NEW');
        Observer.Expect('stored', '110510/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubA_Modify_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubA";
        Stored: Record "XA XSD SubA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubA(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Modify(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '10');
        Observer.Expect('l1', 'SA.BME r=1/11/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l2', 'SB.BME r=1/10011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l3', 'SM.BME r=1/40011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l4', 'A.BM r=1/110011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'T.M r=1/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'A.M r=1/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'A.AM r=1/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l8', 'SA.AME r=1/110511/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l9', 'SB.AME r=1/110511/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l10', 'SM.AME r=1/110511/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('after', '1/110511/NEW');
        Observer.Expect('stored', '110511/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubA_Delete_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubA";
        Stored: Record "XA XSD SubA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubA(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Delete(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '10');
        Observer.Expect('l1', 'SA.BDE r=1/11/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l2', 'SB.BDE r=1/10011/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l3', 'SM.BDE r=1/40011/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l4', 'A.BD r=1/110011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'T.D r=1/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'A.D r=1/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'A.AD r=1/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'SA.ADE r=1/110511/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l9', 'SB.ADE r=1/110511/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l10', 'SM.ADE r=1/110511/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('after', '1/110511/NEW');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;



    [Test]
    procedure SubA_Insert_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubA";
        Stored: Record "XA XSD SubA";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row.Init();
        Row."Entry No." := 1;
        Row.Serial := 10;
        Row.Validate(Name, 'NEW');
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Insert(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '6');
        Observer.Expect('l1', 'SA.BIE r=1/10/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l2', 'SB.BIE r=1/10010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l3', 'SM.BIE r=1/40010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l4', 'SA.AIE r=1/110010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l5', 'SB.AIE r=1/110010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l6', 'SM.AIE r=1/110010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('after', '1/110010/NEW');
        Observer.Expect('stored', '110010/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubA_Modify_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubA";
        Stored: Record "XA XSD SubA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubA(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Modify(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '6');
        Observer.Expect('l1', 'SA.BME r=1/11/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=No');
        Observer.Expect('l2', 'SB.BME r=1/10011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=No');
        Observer.Expect('l3', 'SM.BME r=1/40011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=No');
        Observer.Expect('l4', 'SA.AME r=1/110011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=No');
        Observer.Expect('l5', 'SB.AME r=1/110011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=No');
        Observer.Expect('l6', 'SM.AME r=1/110011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=No');
        Observer.Expect('after', '1/110011/NEW');
        Observer.Expect('stored', '110011/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubA_Delete_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubA";
        Stored: Record "XA XSD SubA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubA(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Delete(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '6');
        Observer.Expect('l1', 'SA.BDE r=1/11/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l2', 'SB.BDE r=1/10011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l3', 'SM.BDE r=1/40011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l4', 'SA.ADE r=1/110011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l5', 'SB.ADE r=1/110011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l6', 'SM.ADE r=1/110011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('after', '1/110011/NEW');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;



    [Test]
    procedure SubA_Validate()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubA";
        Stored: Record "XA XSD SubA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubA(1, 10, 'OLD');
        Row.Get(1);
        Row.Serial := 11;
        Row.SetRange(Serial, 11);
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Validate(Name, 'NEW');
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '9');
        Observer.Expect('l1', 'SA.BVE r=1/11/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l2', 'SB.BVE r=1/10011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l3', 'SM.BVE r=1/40011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l4', 'A.BV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l5', 'T.V r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l6', 'A.AV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l7', 'SA.AVE r=1/110011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l8', 'SB.AVE r=1/110011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l9', 'SM.AVE r=1/110011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('after', '110011/NEW');
        Observer.Expect('stored', '10/OLD');
        Observer.Verify();
    end;



    [Test]
    procedure SubA_DeleteAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubA";
        Stored: Record "XA XSD SubA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubA(1, 10, 'A');
        SeedSubA(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.DeleteAll(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '20');
        Observer.Expect('l1', 'SA.BDE r=1/10/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l2', 'SB.BDE r=1/10010/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l3', 'SM.BDE r=1/40010/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l4', 'A.BD r=1/110010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l5', 'T.D r=1/110510/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l6', 'A.D r=1/110510/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l7', 'A.AD r=1/110510/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l8', 'SA.ADE r=1/110510/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l9', 'SB.ADE r=1/110510/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l10', 'SM.ADE r=1/110510/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l11', 'SA.BDE r=2/20/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l12', 'SB.BDE r=2/10020/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l13', 'SM.BDE r=2/40020/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l14', 'A.BD r=2/110020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l15', 'T.D r=2/110520/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l16', 'A.D r=2/110520/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l17', 'A.AD r=2/110520/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('l18', 'SA.ADE r=2/110520/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l19', 'SB.ADE r=2/110520/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l20', 'SM.ADE r=2/110520/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;




    [Test]
    procedure SubA_ModifyAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubA";
        Stored: Record "XA XSD SubA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubA(1, 10, 'A');
        SeedSubA(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.ModifyAll(Name, 'Z', true);
        Log.SetMode('');
        ObserveLog(Observer);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '20');
        Observer.Expect('l1', 'SA.BME r=1/10/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l2', 'SB.BME r=1/10010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l3', 'SM.BME r=1/40010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l4', 'A.BM r=1/110010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l5', 'T.M r=1/110510/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l6', 'A.M r=1/110510/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l7', 'A.AM r=1/110510/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l8', 'SA.AME r=1/110510/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l9', 'SB.AME r=1/110510/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l10', 'SM.AME r=1/110510/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l11', 'SA.BME r=2/20/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l12', 'SB.BME r=2/10020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l13', 'SM.BME r=2/40020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l14', 'A.BM r=2/110020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l15', 'T.M r=2/110520/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l16', 'A.M r=2/110520/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l17', 'A.AM r=2/110520/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l18', 'SA.AME r=2/110520/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l19', 'SB.AME r=2/110520/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l20', 'SM.AME r=2/110520/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('row1', '110510/Z');
        Observer.Expect('row2', '110520/Z');
        Observer.Verify();
    end;




    [Test]
    procedure SubA_DeleteAll_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubA";
        Stored: Record "XA XSD SubA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubA(1, 10, 'A');
        SeedSubA(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.DeleteAll(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '12');
        Observer.Expect('l1', 'SA.BDE r=1/10/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l2', 'SB.BDE r=1/10010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l3', 'SM.BDE r=1/40010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l4', 'SA.ADE r=1/110010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l5', 'SB.ADE r=1/110010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l6', 'SM.ADE r=1/110010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l7', 'SA.BDE r=2/20/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l8', 'SB.BDE r=2/10020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l9', 'SM.BDE r=2/40020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l10', 'SA.ADE r=2/110020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l11', 'SB.ADE r=2/110020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l12', 'SM.ADE r=2/110020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;




    [Test]
    procedure SubA_ModifyAll_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubA";
        Stored: Record "XA XSD SubA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubA(1, 10, 'A');
        SeedSubA(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.ModifyAll(Name, 'Z', false);
        Log.SetMode('');
        ObserveLog(Observer);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '12');
        Observer.Expect('l1', 'SA.BME r=1/10/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l2', 'SB.BME r=1/10010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l3', 'SM.BME r=1/40010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l4', 'SA.AME r=1/110010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l5', 'SB.AME r=1/110010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l6', 'SM.AME r=1/110010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l7', 'SA.BME r=2/20/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l8', 'SB.BME r=2/10020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l9', 'SM.BME r=2/40020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l10', 'SA.AME r=2/110020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l11', 'SB.AME r=2/110020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l12', 'SM.AME r=2/110020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('row1', '110010/Z');
        Observer.Expect('row2', '110020/Z');
        Observer.Verify();
    end;




    [Test]
    procedure SubA_Rename()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubA";
        Stored: Record "XA XSD SubA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubA(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Rename(5);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '10');
        Observer.Expect('l1', 'SA.BRE r=5/11/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l2', 'SB.BRE r=5/10011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l3', 'SM.BRE r=5/40011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l4', 'A.BR r=5/110011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'T.R r=5/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'A.R r=5/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'A.AR r=5/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l8', 'SA.ARE r=5/110511/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l9', 'SB.ARE r=5/110511/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l10', 'SM.ARE r=5/110511/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('after', '5/110511/NEW');
        Observer.Expect('row5', '110511/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubAM_Insert_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAM";
        Stored: Record "XA XSD SubAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row.Init();
        Row."Entry No." := 1;
        Row.Serial := 10;
        Row.Validate(Name, 'NEW');
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Insert(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '13');
        Observer.Expect('l1', 'SA.BIE r=1/10/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l2', 'SB.BIE r=1/10010/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l3', 'SM.BIE r=1/40010/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l4', 'A.BI r=1/110010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'M.BI r=1/110510/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'T.I r=1/110910/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'A.I r=1/110910/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'M.I r=1/110910/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l9', 'A.AI r=1/110910/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l10', 'M.AI r=1/110910/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l11', 'SA.AIE r=1/110910/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l12', 'SB.AIE r=1/110910/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l13', 'SM.AIE r=1/110910/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('after', '1/110910/NEW');
        Observer.Expect('stored', '110910/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubAM_Modify_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAM";
        Stored: Record "XA XSD SubAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Modify(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '13');
        Observer.Expect('l1', 'SA.BME r=1/11/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l2', 'SB.BME r=1/10011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l3', 'SM.BME r=1/40011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l4', 'A.BM r=1/110011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'M.BM r=1/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'T.M r=1/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'A.M r=1/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'M.M r=1/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l9', 'A.AM r=1/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l10', 'M.AM r=1/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l11', 'SA.AME r=1/110911/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l12', 'SB.AME r=1/110911/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l13', 'SM.AME r=1/110911/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('after', '1/110911/NEW');
        Observer.Expect('stored', '110911/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubAM_Delete_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAM";
        Stored: Record "XA XSD SubAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Delete(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '13');
        Observer.Expect('l1', 'SA.BDE r=1/11/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l2', 'SB.BDE r=1/10011/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l3', 'SM.BDE r=1/40011/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l4', 'A.BD r=1/110011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'M.BD r=1/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'T.D r=1/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'A.D r=1/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'M.D r=1/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l9', 'A.AD r=1/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l10', 'M.AD r=1/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l11', 'SA.ADE r=1/110911/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l12', 'SB.ADE r=1/110911/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l13', 'SM.ADE r=1/110911/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('after', '1/110911/NEW');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;



    [Test]
    procedure SubAM_Insert_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAM";
        Stored: Record "XA XSD SubAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row.Init();
        Row."Entry No." := 1;
        Row.Serial := 10;
        Row.Validate(Name, 'NEW');
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Insert(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '6');
        Observer.Expect('l1', 'SA.BIE r=1/10/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l2', 'SB.BIE r=1/10010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l3', 'SM.BIE r=1/40010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l4', 'SA.AIE r=1/110010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l5', 'SB.AIE r=1/110010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l6', 'SM.AIE r=1/110010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('after', '1/110010/NEW');
        Observer.Expect('stored', '110010/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubAM_Modify_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAM";
        Stored: Record "XA XSD SubAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Modify(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '6');
        Observer.Expect('l1', 'SA.BME r=1/11/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=No');
        Observer.Expect('l2', 'SB.BME r=1/10011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=No');
        Observer.Expect('l3', 'SM.BME r=1/40011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=No');
        Observer.Expect('l4', 'SA.AME r=1/110011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=No');
        Observer.Expect('l5', 'SB.AME r=1/110011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=No');
        Observer.Expect('l6', 'SM.AME r=1/110011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=No');
        Observer.Expect('after', '1/110011/NEW');
        Observer.Expect('stored', '110011/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubAM_Delete_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAM";
        Stored: Record "XA XSD SubAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Delete(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '6');
        Observer.Expect('l1', 'SA.BDE r=1/11/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l2', 'SB.BDE r=1/10011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l3', 'SM.BDE r=1/40011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l4', 'SA.ADE r=1/110011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l5', 'SB.ADE r=1/110011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l6', 'SM.ADE r=1/110011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('after', '1/110011/NEW');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;



    [Test]
    procedure SubAM_Validate()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAM";
        Stored: Record "XA XSD SubAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAM(1, 10, 'OLD');
        Row.Get(1);
        Row.Serial := 11;
        Row.SetRange(Serial, 11);
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Validate(Name, 'NEW');
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '11');
        Observer.Expect('l1', 'SA.BVE r=1/11/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l2', 'SB.BVE r=1/10011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l3', 'SM.BVE r=1/40011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l4', 'A.BV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l5', 'M.BV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l6', 'T.V r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l7', 'A.AV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l8', 'M.AV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l9', 'SA.AVE r=1/110011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l10', 'SB.AVE r=1/110011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l11', 'SM.AVE r=1/110011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('after', '110011/NEW');
        Observer.Expect('stored', '10/OLD');
        Observer.Verify();
    end;



    [Test]
    procedure SubAM_DeleteAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAM";
        Stored: Record "XA XSD SubAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAM(1, 10, 'A');
        SeedSubAM(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.DeleteAll(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '26');
        Observer.Expect('l1', 'SA.BDE r=1/10/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l2', 'SB.BDE r=1/10010/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l3', 'SM.BDE r=1/40010/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l4', 'A.BD r=1/110010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l5', 'M.BD r=1/110510/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l6', 'T.D r=1/110910/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l7', 'A.D r=1/110910/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l8', 'M.D r=1/110910/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l9', 'A.AD r=1/110910/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l10', 'M.AD r=1/110910/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l11', 'SA.ADE r=1/110910/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l12', 'SB.ADE r=1/110910/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l13', 'SM.ADE r=1/110910/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l14', 'SA.BDE r=2/20/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l15', 'SB.BDE r=2/10020/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l16', 'SM.BDE r=2/40020/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l17', 'A.BD r=2/110020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l18', 'M.BD r=2/110520/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l19', 'T.D r=2/110920/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l20', 'A.D r=2/110920/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l21', 'M.D r=2/110920/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l22', 'A.AD r=2/110920/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('l23', 'M.AD r=2/110920/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('l24', 'SA.ADE r=2/110920/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l25', 'SB.ADE r=2/110920/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l26', 'SM.ADE r=2/110920/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;




    [Test]
    procedure SubAM_ModifyAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAM";
        Stored: Record "XA XSD SubAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAM(1, 10, 'A');
        SeedSubAM(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.ModifyAll(Name, 'Z', true);
        Log.SetMode('');
        ObserveLog(Observer);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '26');
        Observer.Expect('l1', 'SA.BME r=1/10/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l2', 'SB.BME r=1/10010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l3', 'SM.BME r=1/40010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l4', 'A.BM r=1/110010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l5', 'M.BM r=1/110510/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l6', 'T.M r=1/110910/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l7', 'A.M r=1/110910/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l8', 'M.M r=1/110910/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l9', 'A.AM r=1/110910/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l10', 'M.AM r=1/110910/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l11', 'SA.AME r=1/110910/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l12', 'SB.AME r=1/110910/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l13', 'SM.AME r=1/110910/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l14', 'SA.BME r=2/20/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l15', 'SB.BME r=2/10020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l16', 'SM.BME r=2/40020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l17', 'A.BM r=2/110020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l18', 'M.BM r=2/110520/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l19', 'T.M r=2/110920/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l20', 'A.M r=2/110920/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l21', 'M.M r=2/110920/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l22', 'A.AM r=2/110920/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l23', 'M.AM r=2/110920/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l24', 'SA.AME r=2/110920/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l25', 'SB.AME r=2/110920/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l26', 'SM.AME r=2/110920/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('row1', '110910/Z');
        Observer.Expect('row2', '110920/Z');
        Observer.Verify();
    end;




    [Test]
    procedure SubAM_DeleteAll_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAM";
        Stored: Record "XA XSD SubAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAM(1, 10, 'A');
        SeedSubAM(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.DeleteAll(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '12');
        Observer.Expect('l1', 'SA.BDE r=1/10/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l2', 'SB.BDE r=1/10010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l3', 'SM.BDE r=1/40010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l4', 'SA.ADE r=1/110010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l5', 'SB.ADE r=1/110010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l6', 'SM.ADE r=1/110010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l7', 'SA.BDE r=2/20/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l8', 'SB.BDE r=2/10020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l9', 'SM.BDE r=2/40020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l10', 'SA.ADE r=2/110020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l11', 'SB.ADE r=2/110020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l12', 'SM.ADE r=2/110020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;




    [Test]
    procedure SubAM_ModifyAll_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAM";
        Stored: Record "XA XSD SubAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAM(1, 10, 'A');
        SeedSubAM(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.ModifyAll(Name, 'Z', false);
        Log.SetMode('');
        ObserveLog(Observer);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '12');
        Observer.Expect('l1', 'SA.BME r=1/10/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l2', 'SB.BME r=1/10010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l3', 'SM.BME r=1/40010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l4', 'SA.AME r=1/110010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l5', 'SB.AME r=1/110010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l6', 'SM.AME r=1/110010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l7', 'SA.BME r=2/20/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l8', 'SB.BME r=2/10020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l9', 'SM.BME r=2/40020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l10', 'SA.AME r=2/110020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l11', 'SB.AME r=2/110020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l12', 'SM.AME r=2/110020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('row1', '110010/Z');
        Observer.Expect('row2', '110020/Z');
        Observer.Verify();
    end;




    [Test]
    procedure SubAM_Rename()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAM";
        Stored: Record "XA XSD SubAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Rename(5);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '13');
        Observer.Expect('l1', 'SA.BRE r=5/11/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l2', 'SB.BRE r=5/10011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l3', 'SM.BRE r=5/40011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l4', 'A.BR r=5/110011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'M.BR r=5/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'T.R r=5/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'A.R r=5/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'M.R r=5/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l9', 'A.AR r=5/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l10', 'M.AR r=5/110911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l11', 'SA.ARE r=5/110911/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l12', 'SB.ARE r=5/110911/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l13', 'SM.ARE r=5/110911/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('after', '5/110911/NEW');
        Observer.Expect('row5', '110911/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubAB_Insert_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAB";
        Stored: Record "XA XSD SubAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row.Init();
        Row."Entry No." := 1;
        Row.Serial := 10;
        Row.Validate(Name, 'NEW');
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Insert(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '13');
        Observer.Expect('l1', 'SA.BIE r=1/10/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l2', 'SB.BIE r=1/10010/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l3', 'SM.BIE r=1/40010/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l4', 'A.BI r=1/110010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'B.BI r=1/110510/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'T.I r=1/110610/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'A.I r=1/110610/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'B.I r=1/110610/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l9', 'A.AI r=1/110610/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l10', 'B.AI r=1/110610/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l11', 'SA.AIE r=1/110610/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l12', 'SB.AIE r=1/110610/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l13', 'SM.AIE r=1/110610/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('after', '1/110610/NEW');
        Observer.Expect('stored', '110610/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubAB_Modify_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAB";
        Stored: Record "XA XSD SubAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAB(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Modify(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '13');
        Observer.Expect('l1', 'SA.BME r=1/11/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l2', 'SB.BME r=1/10011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l3', 'SM.BME r=1/40011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l4', 'A.BM r=1/110011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'B.BM r=1/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'T.M r=1/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'A.M r=1/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'B.M r=1/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l9', 'A.AM r=1/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l10', 'B.AM r=1/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l11', 'SA.AME r=1/110611/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l12', 'SB.AME r=1/110611/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l13', 'SM.AME r=1/110611/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('after', '1/110611/NEW');
        Observer.Expect('stored', '110611/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubAB_Delete_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAB";
        Stored: Record "XA XSD SubAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAB(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Delete(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '13');
        Observer.Expect('l1', 'SA.BDE r=1/11/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l2', 'SB.BDE r=1/10011/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l3', 'SM.BDE r=1/40011/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l4', 'A.BD r=1/110011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'B.BD r=1/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'T.D r=1/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'A.D r=1/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'B.D r=1/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l9', 'A.AD r=1/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l10', 'B.AD r=1/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l11', 'SA.ADE r=1/110611/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l12', 'SB.ADE r=1/110611/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l13', 'SM.ADE r=1/110611/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('after', '1/110611/NEW');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;



    [Test]
    procedure SubAB_Insert_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAB";
        Stored: Record "XA XSD SubAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row.Init();
        Row."Entry No." := 1;
        Row.Serial := 10;
        Row.Validate(Name, 'NEW');
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Insert(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '6');
        Observer.Expect('l1', 'SA.BIE r=1/10/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l2', 'SB.BIE r=1/10010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l3', 'SM.BIE r=1/40010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l4', 'SA.AIE r=1/110010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l5', 'SB.AIE r=1/110010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l6', 'SM.AIE r=1/110010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('after', '1/110010/NEW');
        Observer.Expect('stored', '110010/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubAB_Modify_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAB";
        Stored: Record "XA XSD SubAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAB(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Modify(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '6');
        Observer.Expect('l1', 'SA.BME r=1/11/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=No');
        Observer.Expect('l2', 'SB.BME r=1/10011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=No');
        Observer.Expect('l3', 'SM.BME r=1/40011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=No');
        Observer.Expect('l4', 'SA.AME r=1/110011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=No');
        Observer.Expect('l5', 'SB.AME r=1/110011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=No');
        Observer.Expect('l6', 'SM.AME r=1/110011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=No');
        Observer.Expect('after', '1/110011/NEW');
        Observer.Expect('stored', '110011/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubAB_Delete_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAB";
        Stored: Record "XA XSD SubAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAB(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Delete(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '6');
        Observer.Expect('l1', 'SA.BDE r=1/11/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l2', 'SB.BDE r=1/10011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l3', 'SM.BDE r=1/40011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l4', 'SA.ADE r=1/110011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l5', 'SB.ADE r=1/110011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l6', 'SM.ADE r=1/110011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('after', '1/110011/NEW');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;



    [Test]
    procedure SubAB_Validate()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAB";
        Stored: Record "XA XSD SubAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAB(1, 10, 'OLD');
        Row.Get(1);
        Row.Serial := 11;
        Row.SetRange(Serial, 11);
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Validate(Name, 'NEW');
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '11');
        Observer.Expect('l1', 'SA.BVE r=1/11/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l2', 'SB.BVE r=1/10011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l3', 'SM.BVE r=1/40011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l4', 'A.BV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l5', 'B.BV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l6', 'T.V r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l7', 'A.AV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l8', 'B.AV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l9', 'SA.AVE r=1/110011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l10', 'SB.AVE r=1/110011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l11', 'SM.AVE r=1/110011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('after', '110011/NEW');
        Observer.Expect('stored', '10/OLD');
        Observer.Verify();
    end;



    [Test]
    procedure SubAB_DeleteAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAB";
        Stored: Record "XA XSD SubAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAB(1, 10, 'A');
        SeedSubAB(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.DeleteAll(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '26');
        Observer.Expect('l1', 'SA.BDE r=1/10/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l2', 'SB.BDE r=1/10010/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l3', 'SM.BDE r=1/40010/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l4', 'A.BD r=1/110010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l5', 'B.BD r=1/110510/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l6', 'T.D r=1/110610/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l7', 'A.D r=1/110610/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l8', 'B.D r=1/110610/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l9', 'A.AD r=1/110610/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l10', 'B.AD r=1/110610/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l11', 'SA.ADE r=1/110610/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l12', 'SB.ADE r=1/110610/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l13', 'SM.ADE r=1/110610/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l14', 'SA.BDE r=2/20/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l15', 'SB.BDE r=2/10020/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l16', 'SM.BDE r=2/40020/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l17', 'A.BD r=2/110020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l18', 'B.BD r=2/110520/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l19', 'T.D r=2/110620/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l20', 'A.D r=2/110620/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l21', 'B.D r=2/110620/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l22', 'A.AD r=2/110620/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('l23', 'B.AD r=2/110620/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('l24', 'SA.ADE r=2/110620/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l25', 'SB.ADE r=2/110620/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l26', 'SM.ADE r=2/110620/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;




    [Test]
    procedure SubAB_ModifyAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAB";
        Stored: Record "XA XSD SubAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAB(1, 10, 'A');
        SeedSubAB(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.ModifyAll(Name, 'Z', true);
        Log.SetMode('');
        ObserveLog(Observer);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '26');
        Observer.Expect('l1', 'SA.BME r=1/10/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l2', 'SB.BME r=1/10010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l3', 'SM.BME r=1/40010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l4', 'A.BM r=1/110010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l5', 'B.BM r=1/110510/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l6', 'T.M r=1/110610/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l7', 'A.M r=1/110610/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l8', 'B.M r=1/110610/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l9', 'A.AM r=1/110610/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l10', 'B.AM r=1/110610/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l11', 'SA.AME r=1/110610/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l12', 'SB.AME r=1/110610/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l13', 'SM.AME r=1/110610/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l14', 'SA.BME r=2/20/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l15', 'SB.BME r=2/10020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l16', 'SM.BME r=2/40020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l17', 'A.BM r=2/110020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l18', 'B.BM r=2/110520/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l19', 'T.M r=2/110620/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l20', 'A.M r=2/110620/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l21', 'B.M r=2/110620/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l22', 'A.AM r=2/110620/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l23', 'B.AM r=2/110620/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l24', 'SA.AME r=2/110620/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l25', 'SB.AME r=2/110620/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l26', 'SM.AME r=2/110620/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('row1', '110610/Z');
        Observer.Expect('row2', '110620/Z');
        Observer.Verify();
    end;




    [Test]
    procedure SubAB_DeleteAll_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAB";
        Stored: Record "XA XSD SubAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAB(1, 10, 'A');
        SeedSubAB(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.DeleteAll(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '12');
        Observer.Expect('l1', 'SA.BDE r=1/10/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l2', 'SB.BDE r=1/10010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l3', 'SM.BDE r=1/40010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l4', 'SA.ADE r=1/110010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l5', 'SB.ADE r=1/110010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l6', 'SM.ADE r=1/110010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l7', 'SA.BDE r=2/20/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l8', 'SB.BDE r=2/10020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l9', 'SM.BDE r=2/40020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l10', 'SA.ADE r=2/110020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l11', 'SB.ADE r=2/110020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l12', 'SM.ADE r=2/110020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;




    [Test]
    procedure SubAB_ModifyAll_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAB";
        Stored: Record "XA XSD SubAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAB(1, 10, 'A');
        SeedSubAB(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.ModifyAll(Name, 'Z', false);
        Log.SetMode('');
        ObserveLog(Observer);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '12');
        Observer.Expect('l1', 'SA.BME r=1/10/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l2', 'SB.BME r=1/10010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l3', 'SM.BME r=1/40010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l4', 'SA.AME r=1/110010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l5', 'SB.AME r=1/110010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l6', 'SM.AME r=1/110010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l7', 'SA.BME r=2/20/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l8', 'SB.BME r=2/10020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l9', 'SM.BME r=2/40020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l10', 'SA.AME r=2/110020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l11', 'SB.AME r=2/110020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l12', 'SM.AME r=2/110020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('row1', '110010/Z');
        Observer.Expect('row2', '110020/Z');
        Observer.Verify();
    end;




    [Test]
    procedure SubAB_Rename()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubAB";
        Stored: Record "XA XSD SubAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubAB(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Rename(5);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '13');
        Observer.Expect('l1', 'SA.BRE r=5/11/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l2', 'SB.BRE r=5/10011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l3', 'SM.BRE r=5/40011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l4', 'A.BR r=5/110011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'B.BR r=5/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'T.R r=5/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'A.R r=5/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'B.R r=5/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l9', 'A.AR r=5/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l10', 'B.AR r=5/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l11', 'SA.ARE r=5/110611/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l12', 'SB.ARE r=5/110611/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l13', 'SM.ARE r=5/110611/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('after', '5/110611/NEW');
        Observer.Expect('row5', '110611/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubABM_Insert_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubABM";
        Stored: Record "XA XSD SubABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row.Init();
        Row."Entry No." := 1;
        Row.Serial := 10;
        Row.Validate(Name, 'NEW');
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Insert(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '16');
        Observer.Expect('l1', 'SA.BIE r=1/10/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l2', 'SB.BIE r=1/10010/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l3', 'SM.BIE r=1/40010/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l4', 'A.BI r=1/110010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'B.BI r=1/110510/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'M.BI r=1/110610/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'T.I r=1/111010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'A.I r=1/111010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l9', 'B.I r=1/111010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l10', 'M.I r=1/111010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l11', 'A.AI r=1/111010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l12', 'B.AI r=1/111010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l13', 'M.AI r=1/111010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l14', 'SA.AIE r=1/111010/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l15', 'SB.AIE r=1/111010/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l16', 'SM.AIE r=1/111010/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('after', '1/111010/NEW');
        Observer.Expect('stored', '111010/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubABM_Modify_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubABM";
        Stored: Record "XA XSD SubABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubABM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Modify(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '16');
        Observer.Expect('l1', 'SA.BME r=1/11/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l2', 'SB.BME r=1/10011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l3', 'SM.BME r=1/40011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l4', 'A.BM r=1/110011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'B.BM r=1/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'M.BM r=1/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'T.M r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'A.M r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l9', 'B.M r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l10', 'M.M r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l11', 'A.AM r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l12', 'B.AM r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l13', 'M.AM r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l14', 'SA.AME r=1/111011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l15', 'SB.AME r=1/111011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l16', 'SM.AME r=1/111011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('after', '1/111011/NEW');
        Observer.Expect('stored', '111011/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubABM_Delete_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubABM";
        Stored: Record "XA XSD SubABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubABM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Delete(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '16');
        Observer.Expect('l1', 'SA.BDE r=1/11/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l2', 'SB.BDE r=1/10011/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l3', 'SM.BDE r=1/40011/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l4', 'A.BD r=1/110011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'B.BD r=1/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'M.BD r=1/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'T.D r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'A.D r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l9', 'B.D r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l10', 'M.D r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l11', 'A.AD r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l12', 'B.AD r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l13', 'M.AD r=1/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l14', 'SA.ADE r=1/111011/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l15', 'SB.ADE r=1/111011/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('l16', 'SM.ADE r=1/111011/NEW rf=[Name: NEW] rk=Name rt=Yes');
        Observer.Expect('after', '1/111011/NEW');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;



    [Test]
    procedure SubABM_Insert_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubABM";
        Stored: Record "XA XSD SubABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row.Init();
        Row."Entry No." := 1;
        Row.Serial := 10;
        Row.Validate(Name, 'NEW');
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Insert(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '6');
        Observer.Expect('l1', 'SA.BIE r=1/10/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l2', 'SB.BIE r=1/10010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l3', 'SM.BIE r=1/40010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l4', 'SA.AIE r=1/110010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l5', 'SB.AIE r=1/110010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l6', 'SM.AIE r=1/110010/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('after', '1/110010/NEW');
        Observer.Expect('stored', '110010/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubABM_Modify_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubABM";
        Stored: Record "XA XSD SubABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubABM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Modify(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '6');
        Observer.Expect('l1', 'SA.BME r=1/11/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=No');
        Observer.Expect('l2', 'SB.BME r=1/10011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=No');
        Observer.Expect('l3', 'SM.BME r=1/40011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=No');
        Observer.Expect('l4', 'SA.AME r=1/110011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=No');
        Observer.Expect('l5', 'SB.AME r=1/110011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=No');
        Observer.Expect('l6', 'SM.AME r=1/110011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=No');
        Observer.Expect('after', '1/110011/NEW');
        Observer.Expect('stored', '110011/NEW');
        Observer.Verify();
    end;



    [Test]
    procedure SubABM_Delete_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubABM";
        Stored: Record "XA XSD SubABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubABM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Delete(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '6');
        Observer.Expect('l1', 'SA.BDE r=1/11/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l2', 'SB.BDE r=1/10011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l3', 'SM.BDE r=1/40011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l4', 'SA.ADE r=1/110011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l5', 'SB.ADE r=1/110011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('l6', 'SM.ADE r=1/110011/NEW rf=[Name: NEW] rk=Name rt=No');
        Observer.Expect('after', '1/110011/NEW');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;



    [Test]
    procedure SubABM_Validate()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubABM";
        Stored: Record "XA XSD SubABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubABM(1, 10, 'OLD');
        Row.Get(1);
        Row.Serial := 11;
        Row.SetRange(Serial, 11);
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Validate(Name, 'NEW');
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row.Serial) + '/' + Row.Name);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '13');
        Observer.Expect('l1', 'SA.BVE r=1/11/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l2', 'SB.BVE r=1/10011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l3', 'SM.BVE r=1/40011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l4', 'A.BV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l5', 'B.BV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l6', 'M.BV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l7', 'T.V r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l8', 'A.AV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l9', 'B.AV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l10', 'M.AV r=1/110011/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l11', 'SA.AVE r=1/110011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l12', 'SB.AVE r=1/110011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('l13', 'SM.AVE r=1/110011/NEW rf=[Serial: 11] rk=Name x=1/11/OLD xf=[Serial: 11] xk=Name xc=0 fn=0');
        Observer.Expect('after', '110011/NEW');
        Observer.Expect('stored', '10/OLD');
        Observer.Verify();
    end;



    [Test]
    procedure SubABM_DeleteAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubABM";
        Stored: Record "XA XSD SubABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubABM(1, 10, 'A');
        SeedSubABM(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.DeleteAll(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '32');
        Observer.Expect('l1', 'SA.BDE r=1/10/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l2', 'SB.BDE r=1/10010/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l3', 'SM.BDE r=1/40010/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l4', 'A.BD r=1/110010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l5', 'B.BD r=1/110510/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l6', 'M.BD r=1/110610/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l7', 'T.D r=1/111010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l8', 'A.D r=1/111010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l9', 'B.D r=1/111010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l10', 'M.D r=1/111010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l11', 'A.AD r=1/111010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l12', 'B.AD r=1/111010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l13', 'M.AD r=1/111010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l14', 'SA.ADE r=1/111010/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l15', 'SB.ADE r=1/111010/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l16', 'SM.ADE r=1/111010/A rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l17', 'SA.BDE r=2/20/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l18', 'SB.BDE r=2/10020/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l19', 'SM.BDE r=2/40020/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l20', 'A.BD r=2/110020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l21', 'B.BD r=2/110520/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l22', 'M.BD r=2/110620/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l23', 'T.D r=2/111020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l24', 'A.D r=2/111020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l25', 'B.D r=2/111020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l26', 'M.D r=2/111020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l27', 'A.AD r=2/111020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('l28', 'B.AD r=2/111020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('l29', 'M.AD r=2/111020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('l30', 'SA.ADE r=2/111020/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l31', 'SB.ADE r=2/111020/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('l32', 'SM.ADE r=2/111020/B rf=[Entry No.: 1..2] rk=Name rt=Yes');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;





    [Test]
    procedure SubABM_ModifyAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubABM";
        Stored: Record "XA XSD SubABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubABM(1, 10, 'A');
        SeedSubABM(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.ModifyAll(Name, 'Z', true);
        Log.SetMode('');
        ObserveLog(Observer);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '32');
        Observer.Expect('l1', 'SA.BME r=1/10/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l2', 'SB.BME r=1/10010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l3', 'SM.BME r=1/40010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l4', 'A.BM r=1/110010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l5', 'B.BM r=1/110510/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l6', 'M.BM r=1/110610/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l7', 'T.M r=1/111010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l8', 'A.M r=1/111010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l9', 'B.M r=1/111010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l10', 'M.M r=1/111010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l11', 'A.AM r=1/111010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l12', 'B.AM r=1/111010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l13', 'M.AM r=1/111010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l14', 'SA.AME r=1/111010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l15', 'SB.AME r=1/111010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l16', 'SM.AME r=1/111010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l17', 'SA.BME r=2/20/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l18', 'SB.BME r=2/10020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l19', 'SM.BME r=2/40020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l20', 'A.BM r=2/110020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l21', 'B.BM r=2/110520/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l22', 'M.BM r=2/110620/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l23', 'T.M r=2/111020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l24', 'A.M r=2/111020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l25', 'B.M r=2/111020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l26', 'M.M r=2/111020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l27', 'A.AM r=2/111020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l28', 'B.AM r=2/111020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l29', 'M.AM r=2/111020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l30', 'SA.AME r=2/111020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l31', 'SB.AME r=2/111020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('l32', 'SM.AME r=2/111020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=Yes');
        Observer.Expect('row1', '111010/Z');
        Observer.Expect('row2', '111020/Z');
        Observer.Verify();
    end;





    [Test]
    procedure SubABM_DeleteAll_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubABM";
        Stored: Record "XA XSD SubABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubABM(1, 10, 'A');
        SeedSubABM(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.DeleteAll(false);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '12');
        Observer.Expect('l1', 'SA.BDE r=1/10/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l2', 'SB.BDE r=1/10010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l3', 'SM.BDE r=1/40010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l4', 'SA.ADE r=1/110010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l5', 'SB.ADE r=1/110010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l6', 'SM.ADE r=1/110010/A rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l7', 'SA.BDE r=2/20/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l8', 'SB.BDE r=2/10020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l9', 'SM.BDE r=2/40020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l10', 'SA.ADE r=2/110020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l11', 'SB.ADE r=2/110020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('l12', 'SM.ADE r=2/110020/B rf=[Entry No.: 1..2] rk=Name rt=No');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;





    [Test]
    procedure SubABM_ModifyAll_False()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubABM";
        Stored: Record "XA XSD SubABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubABM(1, 10, 'A');
        SeedSubABM(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.ModifyAll(Name, 'Z', false);
        Log.SetMode('');
        ObserveLog(Observer);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '12');
        Observer.Expect('l1', 'SA.BME r=1/10/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l2', 'SB.BME r=1/10010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l3', 'SM.BME r=1/40010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l4', 'SA.AME r=1/110010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l5', 'SB.AME r=1/110010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l6', 'SM.AME r=1/110010/Z rf=[Entry No.: 1..2] rk=Entry No. x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l7', 'SA.BME r=2/20/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l8', 'SB.BME r=2/10020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l9', 'SM.BME r=2/40020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l10', 'SA.AME r=2/110020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l11', 'SB.AME r=2/110020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('l12', 'SM.AME r=2/110020/Z rf=[Entry No.: 1..2] rk=Entry No. x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2 rt=No');
        Observer.Expect('row1', '110010/Z');
        Observer.Expect('row2', '110020/Z');
        Observer.Verify();
    end;





    [Test]
    procedure SubABM_Rename()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SubABM";
        Stored: Record "XA XSD SubABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSubABM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Rename(5);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '16');
        Observer.Expect('l1', 'SA.BRE r=5/11/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l2', 'SB.BRE r=5/10011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l3', 'SM.BRE r=5/40011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=0 rt=Yes');
        Observer.Expect('l4', 'A.BR r=5/110011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'B.BR r=5/110511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'M.BR r=5/110611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'T.R r=5/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'A.R r=5/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l9', 'B.R r=5/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l10', 'M.R r=5/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l11', 'A.AR r=5/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l12', 'B.AR r=5/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l13', 'M.AR r=5/111011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l14', 'SA.ARE r=5/111011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l15', 'SB.ARE r=5/111011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('l16', 'SM.ARE r=5/111011/NEW rf=[Name: NEW] rk=Name x=1/11/NEW xf=[Name: NEW] xk=Name xc=1 rt=Yes');
        Observer.Expect('after', '5/111011/NEW');
        Observer.Expect('row5', '111011/NEW');
        Observer.Verify();
    end;


}
