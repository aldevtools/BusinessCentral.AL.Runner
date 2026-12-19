// The window model (design: one window the client holds, steps onto held rows). The gates read `view_held_whole` (the end of the view
// and its start are held, 20 rows or more): a second `Last` on the last row, the way back of FindFirstField and the refresh of the parts
// on each step of a GoToKey scan. A view of fewer than 20 rows keeps main's answer for each; 25 rows are the served shape.
codeunit 63546 "NB LL Model"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB LL Log";
        Moved: Boolean;

    local procedure Initialize(Count: Integer)
    var
        Row: Record "NB LL Row";
        i: Integer;
    begin
        Row.DeleteAll();
        Log.Take();
        for i := 1 to Count do begin
            Row.Init();
            Row.Id := i;
            Row.Name := 'N' + Format(i);
            Row.Insert();
        end;
    end;

    // The number of reads and calls the step logged (`<count>:` of the log).
    local procedure Check(What: Text; Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        Actual := CopyStr(Actual, 1, StrPos(Actual, ':'));
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;

    [Test]
    procedure Short_12Rows_Last_Last()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(12);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.Last();
        Check('second Last', '0:');
    end;

    [Test]
    procedure Short_19Rows_Last_Last()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(19);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.Last();
        Check('second Last', '0:');
    end;

    [Test]
    procedure Served_25Rows_Last_Last()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(25);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.Last();
        Check('second Last', '0:');
    end;

    [Test]
    procedure Short_12Rows_Last_FindFirstField_Miss()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(12);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.FindFirstField(P.Id, '999');
        Check('FindFirstField miss', '72:');
    end;

    [Test]
    procedure Served_25Rows_Last_FindFirstField_Miss()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(25);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.FindFirstField(P.Id, '999');
        Check('FindFirstField miss', '125:');
    end;

    [Test]
    procedure Short_12Rows_Part_Last_GoToKey()
    var
        P: TestPage "NB LL FnPart";
    begin
        Initialize(12);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.GoToKey(5);
        Check('GoToKey 5', '27:');
    end;

    [Test]
    procedure Served_25Rows_Part_Last_GoToKey()
    var
        P: TestPage "NB LL FnPart";
    begin
        Initialize(25);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.GoToKey(5);
        Check('GoToKey 5', '35:');
    end;
}
