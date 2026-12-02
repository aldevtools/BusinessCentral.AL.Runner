// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// Fixtures used: Probe Observer (69160); XApp A tables "XA XSD SameA", "XA XSD SameAM", "XA XSD SameAB", "XA XSD SameABM"
//   (78344-78347), their extensions in XApp A (78348-78351), XApp B (78296, 78297) and this app (78292, 78293,
//   XRecSameDepObjects.al), the log "XA XSD Log" (78352)
// Probe (al-runner issue 6924): what xRec holds, and in which order the triggers run, when a table and its extension are in
//   the same dependency app (XApp A) and the test is in another app; alone (SameA), with one more extension in the app under
//   test (SameAM), in another dependency app (SameAB), or in both (SameABM). Every extension declares OnBefore/On/OnAfter
//   Insert, Modify and Delete and OnBeforeValidate/OnAfterValidate of Name; each OnBefore trigger writes Serial
//   (A + 500, B + 100, main + 400). The extensions of B and the main app have lower object ids than XApp A's.
// Calls per table: Insert(true) after Init, a field set, Validate(Name), SetRange(Name) and SetCurrentKey(Name); Modify(true)
//   and Delete(true) after Get, Validate(Name), a field change, SetRange(Name) and SetCurrentKey(Name); Validate(Name) after
//   Get, a field change, SetRange(Serial) and SetCurrentKey(Name); DeleteAll(true) and ModifyAll(Name, 'Z', true) of two rows
//   with SetFilter("Entry No.") and SetCurrentKey(Name).
// Facts (BC 27.5, 28.5 and 29.0 gave the same values):
//   Insert, Modify and Delete: in every trigger, xRec is a copy of Rec as the caller passed it (the unsaved Validate and field
//   change, the caller's filters and current key; xRec.Count counts with those filters at that moment). Modify(true): xRec is
//   not the stored row. A write to Rec in an OnBefore trigger is seen in Rec by the later triggers, never in xRec.
//   DeleteAll(true): per row, xRec is the row as read, with the caller's filter and key.
//   ModifyAll(true): per row, xRec is the row as read with the new value, with the caller's filter, and current key "Entry No."
//   (the caller's SetCurrentKey is not kept); xRec.Count is 2 in every trigger.
//   Validate: xRec is the record before the assignment (the stored Name, the unsaved field change), with the caller's filters
//   and key, in the extensions' OnBeforeValidate/OnAfterValidate and in the table's OnValidate.
//   Order: the OnBefore triggers of the extensions; the table's trigger; the On triggers of the extensions; the OnAfter
//   triggers of the extensions. Extensions run in the order XApp A (the table's own app), XApp B, the main app, for every
//   trigger, although the object ids of B's and the main app's extensions are lower than A's.
// Not measured: Rename; Insert/Modify/Delete without triggers (XRecPartialDepTests.al); an extension in a Microsoft app (no
//   Microsoft app that the corpus CI keeps declares an insert, modify or delete trigger in an extension of another app's
//   table); subscribers of the table events.
// BC versions: 27, 28, 29

codeunit 78294 "LT XSD Same Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA XSD Log";

    local procedure ObserveLog(var Observer: Codeunit "Probe Observer")
    var
        i: Integer;
    begin
        Observer.Observe('lines', Format(Log.Count()));
        for i := 1 to Log.Count() do
            Observer.Observe('l' + Format(i), Log.Line(i));
    end;

    local procedure SeedSameA(EntryNo: Integer; NewSerial: Integer; NewName: Text[30])
    var
        Row: Record "XA XSD SameA";
    begin
        Row."Entry No." := EntryNo;
        Row.Serial := NewSerial;
        Row.Name := NewName;
        Row.Insert(false);
    end;

    local procedure SeedSameAM(EntryNo: Integer; NewSerial: Integer; NewName: Text[30])
    var
        Row: Record "XA XSD SameAM";
    begin
        Row."Entry No." := EntryNo;
        Row.Serial := NewSerial;
        Row.Name := NewName;
        Row.Insert(false);
    end;

    local procedure SeedSameAB(EntryNo: Integer; NewSerial: Integer; NewName: Text[30])
    var
        Row: Record "XA XSD SameAB";
    begin
        Row."Entry No." := EntryNo;
        Row.Serial := NewSerial;
        Row.Name := NewName;
        Row.Insert(false);
    end;

    local procedure SeedSameABM(EntryNo: Integer; NewSerial: Integer; NewName: Text[30])
    var
        Row: Record "XA XSD SameABM";
    begin
        Row."Entry No." := EntryNo;
        Row.Serial := NewSerial;
        Row.Name := NewName;
        Row.Insert(false);
    end;

    [Test]
    procedure SameA_Insert_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameA";
        Stored: Record "XA XSD SameA";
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
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '4');
        Observer.Expect('l1', 'A.BI r=1/10/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'T.I r=1/510/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'A.I r=1/510/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'A.AI r=1/510/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('stored', '510/NEW');
        Observer.Verify();
    end;


    [Test]
    procedure SameA_Modify_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameA";
        Stored: Record "XA XSD SameA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameA(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Modify(true);
        Log.SetMode('');
        ObserveLog(Observer);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '4');
        Observer.Expect('l1', 'A.BM r=1/11/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'T.M r=1/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'A.M r=1/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'A.AM r=1/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('stored', '511/NEW');
        Observer.Verify();
    end;


    [Test]
    procedure SameA_Delete_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameA";
        Stored: Record "XA XSD SameA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameA(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Delete(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '4');
        Observer.Expect('l1', 'A.BD r=1/11/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'T.D r=1/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'A.D r=1/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'A.AD r=1/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;


    [Test]
    procedure SameA_Validate()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameA";
        Stored: Record "XA XSD SameA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameA(1, 10, 'OLD');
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
        Observer.Expect('lines', '3');
        Observer.Expect('l1', 'A.BV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l2', 'T.V r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l3', 'A.AV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('after', '11/NEW');
        Observer.Expect('stored', '10/OLD');
        Observer.Verify();
    end;

    [Test]
    procedure SameA_DeleteAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameA";
        Stored: Record "XA XSD SameA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameA(1, 10, 'A');
        SeedSameA(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.DeleteAll(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '8');
        Observer.Expect('l1', 'A.BD r=1/10/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l2', 'T.D r=1/510/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l3', 'A.D r=1/510/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l4', 'A.AD r=1/510/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l5', 'A.BD r=2/20/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l6', 'T.D r=2/520/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l7', 'A.D r=2/520/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l8', 'A.AD r=2/520/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;



    [Test]
    procedure SameA_ModifyAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameA";
        Stored: Record "XA XSD SameA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameA(1, 10, 'A');
        SeedSameA(2, 20, 'B');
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
        Observer.Expect('lines', '8');
        Observer.Expect('l1', 'A.BM r=1/10/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l2', 'T.M r=1/510/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l3', 'A.M r=1/510/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l4', 'A.AM r=1/510/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l5', 'A.BM r=2/20/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l6', 'T.M r=2/520/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l7', 'A.M r=2/520/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l8', 'A.AM r=2/520/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('row1', '510/Z');
        Observer.Expect('row2', '520/Z');
        Observer.Verify();
    end;



    [Test]
    procedure SameAM_Insert_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameAM";
        Stored: Record "XA XSD SameAM";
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
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '7');
        Observer.Expect('l1', 'A.BI r=1/10/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'M.BI r=1/510/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'T.I r=1/910/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'A.I r=1/910/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'M.I r=1/910/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'A.AI r=1/910/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l7', 'M.AI r=1/910/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('stored', '910/NEW');
        Observer.Verify();
    end;


    [Test]
    procedure SameAM_Modify_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameAM";
        Stored: Record "XA XSD SameAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameAM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Modify(true);
        Log.SetMode('');
        ObserveLog(Observer);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '7');
        Observer.Expect('l1', 'A.BM r=1/11/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'M.BM r=1/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'T.M r=1/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'A.M r=1/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'M.M r=1/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'A.AM r=1/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l7', 'M.AM r=1/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('stored', '911/NEW');
        Observer.Verify();
    end;


    [Test]
    procedure SameAM_Delete_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameAM";
        Stored: Record "XA XSD SameAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameAM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Delete(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '7');
        Observer.Expect('l1', 'A.BD r=1/11/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'M.BD r=1/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'T.D r=1/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'A.D r=1/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'M.D r=1/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'A.AD r=1/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'M.AD r=1/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;


    [Test]
    procedure SameAM_Validate()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameAM";
        Stored: Record "XA XSD SameAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameAM(1, 10, 'OLD');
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
        Observer.Expect('lines', '5');
        Observer.Expect('l1', 'A.BV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l2', 'M.BV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l3', 'T.V r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l4', 'A.AV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l5', 'M.AV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('after', '11/NEW');
        Observer.Expect('stored', '10/OLD');
        Observer.Verify();
    end;

    [Test]
    procedure SameAM_DeleteAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameAM";
        Stored: Record "XA XSD SameAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameAM(1, 10, 'A');
        SeedSameAM(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.DeleteAll(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '14');
        Observer.Expect('l1', 'A.BD r=1/10/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l2', 'M.BD r=1/510/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l3', 'T.D r=1/910/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l4', 'A.D r=1/910/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l5', 'M.D r=1/910/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l6', 'A.AD r=1/910/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l7', 'M.AD r=1/910/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l8', 'A.BD r=2/20/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l9', 'M.BD r=2/520/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l10', 'T.D r=2/920/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l11', 'A.D r=2/920/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l12', 'M.D r=2/920/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l13', 'A.AD r=2/920/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('l14', 'M.AD r=2/920/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;



    [Test]
    procedure SameAM_ModifyAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameAM";
        Stored: Record "XA XSD SameAM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameAM(1, 10, 'A');
        SeedSameAM(2, 20, 'B');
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
        Observer.Expect('lines', '14');
        Observer.Expect('l1', 'A.BM r=1/10/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l2', 'M.BM r=1/510/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l3', 'T.M r=1/910/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l4', 'A.M r=1/910/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l5', 'M.M r=1/910/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l6', 'A.AM r=1/910/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l7', 'M.AM r=1/910/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l8', 'A.BM r=2/20/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l9', 'M.BM r=2/520/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l10', 'T.M r=2/920/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l11', 'A.M r=2/920/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l12', 'M.M r=2/920/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l13', 'A.AM r=2/920/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l14', 'M.AM r=2/920/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('row1', '910/Z');
        Observer.Expect('row2', '920/Z');
        Observer.Verify();
    end;



    [Test]
    procedure SameAB_Insert_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameAB";
        Stored: Record "XA XSD SameAB";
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
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '7');
        Observer.Expect('l1', 'A.BI r=1/10/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'B.BI r=1/510/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'T.I r=1/610/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'A.I r=1/610/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'B.I r=1/610/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'A.AI r=1/610/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l7', 'B.AI r=1/610/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('stored', '610/NEW');
        Observer.Verify();
    end;


    [Test]
    procedure SameAB_Modify_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameAB";
        Stored: Record "XA XSD SameAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameAB(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Modify(true);
        Log.SetMode('');
        ObserveLog(Observer);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '7');
        Observer.Expect('l1', 'A.BM r=1/11/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'B.BM r=1/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'T.M r=1/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'A.M r=1/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'B.M r=1/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'A.AM r=1/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l7', 'B.AM r=1/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('stored', '611/NEW');
        Observer.Verify();
    end;


    [Test]
    procedure SameAB_Delete_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameAB";
        Stored: Record "XA XSD SameAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameAB(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Delete(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '7');
        Observer.Expect('l1', 'A.BD r=1/11/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'B.BD r=1/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'T.D r=1/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'A.D r=1/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'B.D r=1/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'A.AD r=1/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'B.AD r=1/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;


    [Test]
    procedure SameAB_Validate()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameAB";
        Stored: Record "XA XSD SameAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameAB(1, 10, 'OLD');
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
        Observer.Expect('lines', '5');
        Observer.Expect('l1', 'A.BV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l2', 'B.BV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l3', 'T.V r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l4', 'A.AV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l5', 'B.AV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('after', '11/NEW');
        Observer.Expect('stored', '10/OLD');
        Observer.Verify();
    end;

    [Test]
    procedure SameAB_DeleteAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameAB";
        Stored: Record "XA XSD SameAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameAB(1, 10, 'A');
        SeedSameAB(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.DeleteAll(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '14');
        Observer.Expect('l1', 'A.BD r=1/10/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l2', 'B.BD r=1/510/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l3', 'T.D r=1/610/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l4', 'A.D r=1/610/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l5', 'B.D r=1/610/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l6', 'A.AD r=1/610/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l7', 'B.AD r=1/610/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l8', 'A.BD r=2/20/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l9', 'B.BD r=2/520/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l10', 'T.D r=2/620/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l11', 'A.D r=2/620/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l12', 'B.D r=2/620/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l13', 'A.AD r=2/620/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('l14', 'B.AD r=2/620/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;



    [Test]
    procedure SameAB_ModifyAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameAB";
        Stored: Record "XA XSD SameAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameAB(1, 10, 'A');
        SeedSameAB(2, 20, 'B');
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
        Observer.Expect('lines', '14');
        Observer.Expect('l1', 'A.BM r=1/10/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l2', 'B.BM r=1/510/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l3', 'T.M r=1/610/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l4', 'A.M r=1/610/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l5', 'B.M r=1/610/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l6', 'A.AM r=1/610/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l7', 'B.AM r=1/610/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l8', 'A.BM r=2/20/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l9', 'B.BM r=2/520/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l10', 'T.M r=2/620/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l11', 'A.M r=2/620/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l12', 'B.M r=2/620/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l13', 'A.AM r=2/620/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l14', 'B.AM r=2/620/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('row1', '610/Z');
        Observer.Expect('row2', '620/Z');
        Observer.Verify();
    end;



    [Test]
    procedure SameABM_Insert_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameABM";
        Stored: Record "XA XSD SameABM";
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
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '10');
        Observer.Expect('l1', 'A.BI r=1/10/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'B.BI r=1/510/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'M.BI r=1/610/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'T.I r=1/1010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'A.I r=1/1010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'B.I r=1/1010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'M.I r=1/1010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'A.AI r=1/1010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l9', 'B.AI r=1/1010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l10', 'M.AI r=1/1010/NEW x=1/10/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('stored', '1010/NEW');
        Observer.Verify();
    end;


    [Test]
    procedure SameABM_Modify_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameABM";
        Stored: Record "XA XSD SameABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameABM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Modify(true);
        Log.SetMode('');
        ObserveLog(Observer);
        if Stored.Get(1) then
            Observer.Observe('stored', Format(Stored.Serial) + '/' + Stored.Name)
        else
            Observer.Observe('stored', 'none');
        Observer.Expect('lines', '10');
        Observer.Expect('l1', 'A.BM r=1/11/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'B.BM r=1/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'M.BM r=1/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'T.M r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'A.M r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'B.M r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'M.M r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'A.AM r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l9', 'B.AM r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l10', 'M.AM r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('stored', '1011/NEW');
        Observer.Verify();
    end;


    [Test]
    procedure SameABM_Delete_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameABM";
        Stored: Record "XA XSD SameABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameABM(1, 10, 'OLD');
        Row.Get(1);
        Row.Validate(Name, 'NEW');
        Row.Serial := 11;
        Row.SetRange(Name, 'NEW');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.Delete(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '10');
        Observer.Expect('l1', 'A.BD r=1/11/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'B.BD r=1/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'M.BD r=1/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'T.D r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'A.D r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'B.D r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'M.D r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'A.AD r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l9', 'B.AD r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l10', 'M.AD r=1/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;


    [Test]
    procedure SameABM_Validate()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameABM";
        Stored: Record "XA XSD SameABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameABM(1, 10, 'OLD');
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
        Observer.Expect('lines', '7');
        Observer.Expect('l1', 'A.BV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l2', 'B.BV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l3', 'M.BV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l4', 'T.V r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l5', 'A.AV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l6', 'B.AV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('l7', 'M.AV r=1/11/NEW x=1/11/OLD xf=[Serial: 11] xk=Name xc=0');
        Observer.Expect('after', '11/NEW');
        Observer.Expect('stored', '10/OLD');
        Observer.Verify();
    end;

    [Test]
    procedure SameABM_DeleteAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameABM";
        Stored: Record "XA XSD SameABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameABM(1, 10, 'A');
        SeedSameABM(2, 20, 'B');
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.DeleteAll(true);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('rows', Format(Stored.Count()));
        Observer.Expect('lines', '20');
        Observer.Expect('l1', 'A.BD r=1/10/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l2', 'B.BD r=1/510/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l3', 'M.BD r=1/610/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l4', 'T.D r=1/1010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l5', 'A.D r=1/1010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l6', 'B.D r=1/1010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l7', 'M.D r=1/1010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=2');
        Observer.Expect('l8', 'A.AD r=1/1010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l9', 'B.AD r=1/1010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l10', 'M.AD r=1/1010/A x=1/10/A xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l11', 'A.BD r=2/20/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l12', 'B.BD r=2/520/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l13', 'M.BD r=2/620/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l14', 'T.D r=2/1020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l15', 'A.D r=2/1020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l16', 'B.D r=2/1020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l17', 'M.D r=2/1020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=1');
        Observer.Expect('l18', 'A.AD r=2/1020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('l19', 'B.AD r=2/1020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('l20', 'M.AD r=2/1020/B x=2/20/B xf=[Entry No.: 1..2] xk=Name xc=0');
        Observer.Expect('rows', '0');
        Observer.Verify();
    end;



    [Test]
    procedure SameABM_ModifyAll_True()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "XA XSD SameABM";
        Stored: Record "XA XSD SameABM";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedSameABM(1, 10, 'A');
        SeedSameABM(2, 20, 'B');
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
        Observer.Expect('l1', 'A.BM r=1/10/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l2', 'B.BM r=1/510/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l3', 'M.BM r=1/610/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l4', 'T.M r=1/1010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l5', 'A.M r=1/1010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l6', 'B.M r=1/1010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l7', 'M.M r=1/1010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l8', 'A.AM r=1/1010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l9', 'B.AM r=1/1010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l10', 'M.AM r=1/1010/Z x=1/10/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l11', 'A.BM r=2/20/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l12', 'B.BM r=2/520/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l13', 'M.BM r=2/620/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l14', 'T.M r=2/1020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l15', 'A.M r=2/1020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l16', 'B.M r=2/1020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l17', 'M.M r=2/1020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l18', 'A.AM r=2/1020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l19', 'B.AM r=2/1020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('l20', 'M.AM r=2/1020/Z x=2/20/Z xf=[Entry No.: 1..2] xk=Entry No. xc=2');
        Observer.Expect('row1', '1010/Z');
        Observer.Expect('row2', '1020/Z');
        Observer.Verify();
    end;


}
