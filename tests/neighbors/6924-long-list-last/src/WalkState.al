// The state a walk of `Last` leaves on a page (round 4): it belongs to the open that walked, it covers the walked function columns
// only, and the moves the cells did not measure (GoToKey, GoToRecord, a second Last) keep main's answer. The pages have the shape of
// the cells: a list with OnAfterGetRecord, OnAfterGetCurrRecord and a function column that reads Rec.
page 63543 "NB LL FnOut"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            group(Top)
            {
                // A control outside the repeater whose value the walk never notes.
                field(Outside; OutsideText()) { ApplicationArea = All; }
            }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Calc; Calc()) { ApplicationArea = All; }
                // A column the page keeps across its refreshes: it reads no record and calls a value-only codeunit procedure.
                field(Fixed; Pure.Text()) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    local procedure Calc(): Text
    begin
        Log.Add('F', Rec.Id);
        exit('v' + Format(Rec.Id));
    end;

    local procedure OutsideText(): Text
    begin
        exit('o' + Format(Rec.Id));
    end;

    var
        Log: Codeunit "NB LL Log";
        Pure: Codeunit "NB LL Pure";
}

codeunit 63544 "NB LL Pure"
{
    procedure Text(): Text
    begin
        exit('x');
    end;
}

codeunit 63545 "NB LL Walk"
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

    local procedure Check(What: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;

    // The log of the step holds no function column: the step runs none of its own (main's answer).
    local procedure CheckNoFunctionColumn(What: Text)
    var
        LogText: Text;
    begin
        LogText := Log.Take();
        if StrPos(LogText, 'F') <> 0 then
            Error('%1: the log holds a function column: %2', What, LogText);
    end;

    [Test]
    procedure FnC_Reopen_OpenEdit_21Rows_Last_Close_OpenEdit_ReadCalc()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(21);
        P.OpenView();
        Moved := P.Last();
        P.Close();
        P.OpenEdit();
        Check('Calc after the reopen', 'v1', P.Calc.Value());
    end;

    [Test]
    procedure FnC_Reopen_OpenView_21Rows_Last_Close_OpenView_ReadCalc()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(21);
        P.OpenView();
        Moved := P.Last();
        P.Close();
        P.OpenView();
        Check('Calc after the reopen', 'v1', P.Calc.Value());
    end;

    [Test]
    procedure FnC_Reopen_OpenEdit_21Rows_Last_Close_OpenEdit_ReadOutside()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(21);
        P.OpenView();
        Moved := P.Last();
        P.Close();
        P.OpenEdit();
        Check('Outside after the reopen', 'o1', P.Outside.Value());
    end;

    [Test]
    procedure FnC_Reopen_OpenEdit_41Rows_Last_Close_OpenEdit_ReadCalc()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        P.Close();
        P.OpenEdit();
        Check('Calc after the reopen', 'v1', P.Calc.Value());
    end;

    [Test]
    procedure FnC_Reopen_OpenView_41Rows_Last_Close_OpenView_GoToKey()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        P.Close();
        P.OpenView();
        Moved := P.GoToKey(30);
        Check('shown', '30', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_21Rows_Last_ReadOutside()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(21);
        P.OpenView();
        Moved := P.Last();
        Check('Outside', 'o21', P.Outside.Value());
    end;

    [Test]
    procedure FnC_OpenView_21Rows_Last_ReadFixed()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(21);
        P.OpenView();
        Moved := P.Last();
        Check('Fixed', 'x', P.Fixed.Value());
    end;

    [Test]
    procedure FnC_OpenView_21Rows_Last_Editable_ReadOutside()
    var
        P: TestPage "NB LL FnOut";
        IsEditable: Boolean;
    begin
        Initialize(21);
        P.OpenView();
        Moved := P.Last();
        IsEditable := P.Editable();
        Check('Outside', 'o21', P.Outside.Value());
    end;

    [Test]
    procedure FnC_OpenView_21Rows_Last_GoToKey()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(21);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.GoToKey(5);
        CheckNoFunctionColumn('GoToKey');
        Check('shown', '5', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_39Rows_Last_GoToKey()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(39);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.GoToKey(5);
        CheckNoFunctionColumn('GoToKey');
        Check('shown', '5', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_39Rows_Last_GoToKey_ReadCalc()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(39);
        P.OpenView();
        Moved := P.Last();
        Moved := P.GoToKey(5);
        Check('Calc', 'v5', P.Calc.Value());
    end;

    [Test]
    procedure FnC_OpenView_21Rows_Last_GoToRecord()
    var
        P: TestPage "NB LL FnOut";
        Row: Record "NB LL Row";
    begin
        Initialize(21);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Row.Get(5);
        Moved := P.GoToRecord(Row);
        CheckNoFunctionColumn('GoToRecord');
        Check('shown', '5', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_39Rows_Last_Last()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(39);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.Last();
        CheckNoFunctionColumn('second Last');
        Check('shown', '39', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_21Rows_Last_Last()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(21);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.Last();
        CheckNoFunctionColumn('second Last');
        Check('shown', '21', P.Id.Value());
    end;
}
