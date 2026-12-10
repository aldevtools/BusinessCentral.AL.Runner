// One test per neighbor shape of the same-dependency-app cell (assumption `table-ext-same-dependency-app`). Each runs the
// statement and keeps the log; the neighbor diff compares main's and head's outcome and assumption ids.
codeunit 78295 "LT XSD Neighbor Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA XSD Log";

    // A subscriber of the table's events next to an extension in the table's app: not in the cell, main's xRec.
    [Test]
    procedure Subscriber_Insert_True()
    var
        Row: Record "XA XSD Sub";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Log.SetMode('on');
        Row.Insert(true);
        Log.SetMode('');
    end;

    // Extensions in the table's app and in two other dependency apps (XApp B, XApp C), none in the app under test: no cell
    // measures it, main's xRec and id order.
    [Test]
    procedure ThreeDepApps_Insert_True()
    var
        Row: Record "XA XSD Three";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Log.SetMode('on');
        Row.Insert(true);
        Log.SetMode('');
    end;

    // Rename in the cell's placement, the extension of the app under test declaring OnRename only (the cells: all three
    // rename triggers in every extension): main's xRec and id order, unflagged.
    [Test]
    procedure Rename_True()
    var
        Row: Record "XA XSD Ren";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Insert(false);
        Log.SetMode('on');
        Row.Rename(2);
        Log.SetMode('');
    end;

    // Two extensions in the table's own app: not in the cell, main's xRec.
    [Test]
    procedure TwoExtensionsInTableApp_Insert_True()
    var
        Row: Record "XA XSD Two";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Log.SetMode('on');
        Row.Insert(true);
        Log.SetMode('');
    end;

    // OnModify declared by two of the three extensions (A and B, B's id lower): main's id order.
    [Test]
    procedure TriggerOfSomeExtensions_Modify_True()
    var
        Row: Record "XA XSD Part";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Insert(false);
        Log.SetMode('on');
        Row.Modify(true);
        Log.SetMode('');
        if Log.Line(1) <> 'M.BM' then
            Error('first line %1', Log.Line(1));
    end;

    // ModifyAll(true) on the primary key: the xRec's key is main's already; only the order of the cell differs.
    [Test]
    procedure ModifyAll_True_PrimaryKey()
    var
        Row: Record "XA XSD SameAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        Seed(1);
        Row.SetFilter("Entry No.", '1..2');
        Log.SetMode('on');
        Row.ModifyAll(Name, 'Z', true);
        Log.SetMode('');
    end;

    // ModifyAll(true) on a temporary record with another key: not measured, the caller's key (main's).
    [Test]
    procedure ModifyAll_True_Temporary()
    var
        Row: Record "XA XSD SameA" temporary;
    begin
        Log.Reset();
        Row."Entry No." := 1;
        Row.Insert(false);
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.ModifyAll(Name, 'Z', true);
        Log.SetMode('');
    end;

    // ModifyAll(true) over marked rows with another key: not measured, the caller's key (main's).
    [Test]
    procedure ModifyAll_True_MarkedOnly()
    var
        Row: Record "XA XSD SameA";
    begin
        Log.Reset();
        Row.DeleteAll();
        SeedA(1);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.ModifyAll(Name, 'Z', true);
        Log.SetMode('');
    end;

    // ModifyAll(false): no trigger runs, nothing served.
    [Test]
    procedure ModifyAll_False()
    var
        Row: Record "XA XSD SameAB";
    begin
        Log.Reset();
        Row.DeleteAll();
        Seed(1);
        Row.SetCurrentKey(Name);
        Log.SetMode('on');
        Row.ModifyAll(Name, 'Z', false);
        Log.SetMode('');
    end;

    local procedure Seed(EntryNo: Integer)
    var
        Row: Record "XA XSD SameAB";
    begin
        Row."Entry No." := EntryNo;
        Row.Insert(false);
    end;

    local procedure SeedA(EntryNo: Integer)
    var
        Row: Record "XA XSD SameA";
    begin
        Row."Entry No." := EntryNo;
        Row.Insert(false);
    end;
}
