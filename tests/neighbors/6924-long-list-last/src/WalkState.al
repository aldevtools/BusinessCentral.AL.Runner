// The state a walk of `Last` leaves on a page (round 4): it belongs to the open that walked, it covers the walked function columns
// only, and the steps after it run the columns as a move onto a held row does. The pages have the shape of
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

    local procedure Count(): Text
    var
        LogText: Text;
    begin
        LogText := Log.Take();
        exit(CopyStr(LogText, 1, StrPos(LogText, ':')));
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

    // A second Last on the last row reads nothing; after Previous it reads the last row again.
    [Test]
    procedure FnC_OpenView_21Rows_Last_Editable_Last()
    var
        P: TestPage "NB LL FnOut";
        IsEditable: Boolean;
    begin
        Initialize(21);
        P.OpenView();
        Moved := P.Last();
        IsEditable := P.Editable();
        Log.Take();
        Moved := P.Last();
        Check('log of the second Last', '0:', Count());
        Check('shown', '21', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_21Rows_Last_Previous_Last()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(21);
        P.OpenView();
        Moved := P.Last();
        Moved := P.Previous();
        Log.Take();
        Moved := P.Last();
        Check('log of Last after Previous', '5:', Count());
        Check('shown', '21', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_21Rows_Last_Close_OpenView_Last_Last()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(21);
        P.OpenView();
        Moved := P.Last();
        P.Close();
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.Last();
        Check('log of the second Last', '0:', Count());
        Check('shown', '21', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_41Rows_Last_FindFirstField_Miss()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.FindFirstField(P.Id, '999');
        Check('log of the missed search', '205:', Count());
        Check('shown', '41', P.Id.Value());
    end;

    // The way back of a search that found nothing, after a walk within main's block: main's answer.
    [Test]
    procedure FnC_OpenView_21Rows_Last_FindFirstField_Miss()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(21);
        P.OpenView();
        Moved := P.Last();
        Moved := P.FindFirstField(P.Id, '999');
        Check('shown', '21', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_41Rows_Last_Last()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.Last();
        Check('log of the second Last', '0:', Count());
        Check('shown', '41', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_41Rows_Last_GoToKey()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.GoToKey(30);
        Check('log of GoToKey', '150:', Count());
        Check('shown', '30', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_41Rows_Last_GoToRecord()
    var
        P: TestPage "NB LL FnOut";
        Row: Record "NB LL Row";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        Row.Get(30);
        Log.Take();
        Moved := P.GoToRecord(Row);
        Check('log of GoToRecord', '150:', Count());
        Check('shown', '30', P.Id.Value());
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
        Check('log of the second Last', '0:', Count());
        Check('shown', '39', P.Id.Value());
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
        Moved := P.GoToKey(30);
        Check('log of GoToKey', '150:', Count());
        Check('shown', '30', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_39Rows_Last_GoToKey_Previous()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(39);
        P.OpenView();
        Moved := P.Last();
        Moved := P.GoToKey(30);
        Log.Take();
        Moved := P.Previous();
        Check('log of Previous after GoToKey', '5:', Count());
        Check('shown', '29', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_20Rows_Last_Last()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(20);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.Last();
        Check('log of the second Last', '0:', Count());
        Check('shown', '20', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_19Rows_Last_Previous()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(19);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.Previous();
        // R18;R18;F18;C18;F18 (measured on this page shape: a move onto a held row runs the function columns, at any row count).
        Check('log of Previous', '5:', Count());
        Check('shown', '18', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_41Rows_Last_FindPreviousField_Miss()
    var
        P: TestPage "NB LL FnOut";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.FindPreviousField(P.Id, '999');
        Check('log of the missed search', '205:', Count());
        Check('shown', '41', P.Id.Value());
    end;

    [Test]
    procedure FnC_OpenView_41Rows_Last_GoToRecord_Miss()
    var
        P: TestPage "NB LL FnOut";
        Row: Record "NB LL Row";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        Row.Id := 999;
        asserterror P.GoToRecord(Row);
        Check('Calc after the miss', 'v41', P.Calc.Value());
    end;

    [Test]
    procedure FnFind_OpenView_41Rows_Last_Previous()
    var
        P: TestPage "NB LL FnFind";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.Previous();
        Check('log of Previous', '6:', Count());
        Check('shown', '40', P.Id.Value());
    end;

    [Test]
    procedure Part_OpenView_41Rows_ReadPart_Last_GoToKey()
    var
        P: TestPage "NB LL Part";
    begin
        Initialize(41);
        P.OpenView();
        Check('part', '1', P.Details.PartId.Value());
        Moved := P.Last();
        Log.Take();
        Moved := P.GoToKey(30);
        Check('log of GoToKey', '150:', Count());
        Check('shown', '30', P.Id.Value());
    end;

    [Test]
    procedure FnEditNoC_OpenEdit_41Rows_Last_Previous()
    var
        P: TestPage "NB LL FnEditNoC";
    begin
        Initialize(41);
        P.OpenEdit();
        Moved := P.Last();
        Log.Take();
        Moved := P.Previous();
        Check('log of Previous', '0:', Count());
        Check('shown', '40', P.Id.Value());
    end;

    [Test]
    procedure FnEdit_OpenEdit_41Rows_Last_Next()
    var
        P: TestPage "NB LL FnEdit";
    begin
        Initialize(41);
        P.OpenEdit();
        Moved := P.Last();
        Log.Take();
        Moved := P.Next();
        Check('log of Next onto the blank line', '3:', Count());
    end;
}
