// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// Fixtures used: Probe Observer (69160); XApp A tables "XA XSD SameA", "XA XSD SameAM", "XA XSD SameAB", "XA XSD SameABM"
//   (78344-78347), their extensions in XApp A (78348-78351), XApp B (78296, 78297) and this app (78292, 78293,
//   XRecSameDepObjects.al), the log "XA XSD Log" (78352)
// Probe (al-runner issue 6924): what xRec holds, and in which order the triggers run, when a table and its extension are in
//   the same dependency app (XApp A) and the test is in another app; alone (SameA), with one more extension in the app under
//   test (SameAM), in another dependency app (SameAB), or in both (SameABM). Every extension declares OnBefore/On/OnAfter
//   Insert, Modify, Delete and Rename and OnBeforeValidate/OnAfterValidate of Name; each OnBefore trigger writes Serial
//   (A + 500, B + 100, main + 400). The extensions of B and the main app have lower object ids than XApp A's. No subscriber
//   subscribes to these tables' events (with subscribers: XRecSameDepSubTests.al).
// Calls per table: Insert(true) after Init, a field set, Validate(Name), SetRange(Name) and SetCurrentKey(Name); Modify(true),
//   Delete(true) and Rename(5) after Get, Validate(Name), a field change, SetRange(Name) and SetCurrentKey(Name); Validate(Name)
//   after Get, a field change, SetRange(Serial) and SetCurrentKey(Name); DeleteAll(true) and ModifyAll(Name, 'Z', true) of two
//   rows with SetFilter("Entry No.") and SetCurrentKey(Name).
// Facts (BC 27.5, 28.5 and 29.0 gave the same values):
//   Insert, Modify and Delete: in every trigger, xRec is a copy of Rec as the caller passed it (the unsaved Validate and field
//   change, the caller's filters and current key; xRec.Count counts with those filters at that moment). Modify(true): xRec is
//   not the stored row. A write to Rec in an OnBefore trigger is seen in Rec by the later triggers, never in xRec.
//   Rename: Rec has the new key already in OnBeforeRename; xRec is Rec as the caller passed it with the old key (the unsaved
//   changes, the caller's filters and key); the order is the one of Modify, with the table's OnRename; the renamed row keeps
//   the OnBefore triggers' writes.
//   DeleteAll(true): per row, xRec is the row as read, with the caller's filter and key.
//   ModifyAll(true): per row, xRec is the row as read with the new value, with the caller's filter, and current key "Entry No."
//   (the caller's SetCurrentKey is not kept); xRec.Count is 2 in every trigger.
//   Validate: xRec is the record before the assignment (the stored Name, the unsaved field change), with the caller's filters
//   and key, in the extensions' OnBeforeValidate/OnAfterValidate and in the table's OnValidate.
//   Order: the OnBefore triggers of the extensions; the table's trigger; the On triggers of the extensions; the OnAfter
//   triggers of the extensions. Extensions run in the order XApp A (the table's own app), XApp B, the main app, for every
//   trigger, although the object ids of B's and the main app's extensions are lower than A's.
// Not measured: Insert/Modify/Delete without triggers (XRecPartialDepTests.al); an extension in a Microsoft app (no
//   Microsoft app that the corpus CI keeps declares an insert, modify or delete trigger in an extension of another app's
//   table).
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
    procedure SameA_Rename()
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
        Row.Rename(5);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '4');
        Observer.Expect('l1', 'A.BR r=5/11/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'T.R r=5/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'A.R r=5/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'A.AR r=5/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('after', '5/511/NEW');
        Observer.Expect('row5', '511/NEW');
        Observer.Verify();
    end;


    [Test]
    procedure SameAM_Rename()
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
        Row.Rename(5);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '7');
        Observer.Expect('l1', 'A.BR r=5/11/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'M.BR r=5/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'T.R r=5/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'A.R r=5/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'M.R r=5/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'A.AR r=5/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l7', 'M.AR r=5/911/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('after', '5/911/NEW');
        Observer.Expect('row5', '911/NEW');
        Observer.Verify();
    end;


    [Test]
    procedure SameAB_Rename()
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
        Row.Rename(5);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '7');
        Observer.Expect('l1', 'A.BR r=5/11/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'B.BR r=5/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'T.R r=5/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'A.R r=5/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'B.R r=5/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'A.AR r=5/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l7', 'B.AR r=5/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('after', '5/611/NEW');
        Observer.Expect('row5', '611/NEW');
        Observer.Verify();
    end;


    [Test]
    procedure SameABM_Rename()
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
        Row.Rename(5);
        Log.SetMode('');
        ObserveLog(Observer);
        Observer.Observe('after', Format(Row."Entry No.") + '/' + Format(Row.Serial) + '/' + Row.Name);
        if Stored.FindSet() then
            repeat
                Observer.Observe('row' + Format(Stored."Entry No."), Format(Stored.Serial) + '/' + Stored.Name);
            until Stored.Next() = 0;
        Observer.Expect('lines', '10');
        Observer.Expect('l1', 'A.BR r=5/11/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l2', 'B.BR r=5/511/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l3', 'M.BR r=5/611/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l4', 'T.R r=5/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l5', 'A.R r=5/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l6', 'B.R r=5/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l7', 'M.R r=5/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=0');
        Observer.Expect('l8', 'A.AR r=5/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l9', 'B.AR r=5/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('l10', 'M.AR r=5/1011/NEW x=1/11/NEW xf=[Name: NEW] xk=Name xc=1');
        Observer.Expect('after', '5/1011/NEW');
        Observer.Expect('row5', '1011/NEW');
        Observer.Verify();
    end;


}
