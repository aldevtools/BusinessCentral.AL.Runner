codeunit 63542 "NB LL Counts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB LL Log";
        ShownId: Text;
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

    // The entries the log holds, as a count: "24:".
    local procedure Count(): Text
    var
        LogText: Text;
    begin
        LogText := Log.Take();
        exit(CopyStr(LogText, 1, StrPos(LogText, ':')));
    end;

    [Test]
    procedure Edit_OpenEdit_20Rows_Last()
    var
        P: TestPage "NB LL Edit";
    begin
        Initialize(20);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '20', P.Id.Value());
        Check('log of Last', '4:', Count());
    end;

    [Test]
    procedure Edit_OpenEdit_21Rows_Last()
    var
        P: TestPage "NB LL Edit";
    begin
        Initialize(21);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '21', P.Id.Value());
        Check('log of Last', '6:', Count());
    end;

    [Test]
    procedure Edit_OpenEdit_39Rows_Last()
    var
        P: TestPage "NB LL Edit";
    begin
        Initialize(39);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '39', P.Id.Value());
        Check('log of Last', '24:', Count());
    end;

    [Test]
    procedure Edit_OpenEdit_41Rows_Last()
    var
        P: TestPage "NB LL Edit";
    begin
        Initialize(41);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '41', P.Id.Value());
        Check('log of Last', '26:', Count());
    end;

    [Test]
    procedure EditNoC_OpenEdit_20Rows_Last()
    var
        P: TestPage "NB LL EditNoC";
    begin
        Initialize(20);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '20', P.Id.Value());
        Check('log of Last', '0:', Count());
    end;

    [Test]
    procedure EditNoC_OpenEdit_21Rows_Last()
    var
        P: TestPage "NB LL EditNoC";
    begin
        Initialize(21);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '21', P.Id.Value());
        Check('log of Last', '2:', Count());
    end;

    [Test]
    procedure EditNoC_OpenEdit_41Rows_Last()
    var
        P: TestPage "NB LL EditNoC";
    begin
        Initialize(41);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '41', P.Id.Value());
        Check('log of Last', '22:', Count());
    end;

    [Test]
    procedure FnEdit_OpenEdit_20Rows_Last()
    var
        P: TestPage "NB LL FnEdit";
    begin
        Initialize(20);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '20', P.Id.Value());
        Check('log of Last', '8:', Count());
    end;

    [Test]
    procedure FnEdit_OpenEdit_21Rows_Last()
    var
        P: TestPage "NB LL FnEdit";
    begin
        Initialize(21);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '21', P.Id.Value());
        Check('log of Last', '11:', Count());
    end;

    [Test]
    procedure FnEdit_OpenEdit_39Rows_Last()
    var
        P: TestPage "NB LL FnEdit";
    begin
        Initialize(39);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '39', P.Id.Value());
        Check('log of Last', '47:', Count());
    end;

    [Test]
    procedure FnEdit_OpenEdit_41Rows_Last()
    var
        P: TestPage "NB LL FnEdit";
    begin
        Initialize(41);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '41', P.Id.Value());
        Check('log of Last', '51:', Count());
    end;

    [Test]
    procedure FnEditNoC_OpenEdit_21Rows_Last()
    var
        P: TestPage "NB LL FnEditNoC";
    begin
        Initialize(21);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '21', P.Id.Value());
        Check('log of Last', '4:', Count());
    end;

    [Test]
    procedure FnEditNoC_OpenEdit_30Rows_Last()
    var
        P: TestPage "NB LL FnEditNoC";
    begin
        Initialize(30);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '30', P.Id.Value());
        Check('log of Last', '22:', Count());
    end;

    [Test]
    procedure FnEditNoC_OpenEdit_41Rows_Last()
    var
        P: TestPage "NB LL FnEditNoC";
    begin
        Initialize(41);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '41', P.Id.Value());
        Check('log of Last', '44:', Count());
    end;

    [Test]
    procedure FnC_OpenView_20Rows_Last()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(20);
        P.OpenView();
        Log.Take();
        Moved := P.Last();
        Check('shown', '20', P.Id.Value());
        Check('log of Last', '5:', Count());
    end;

    [Test]
    procedure FnC_OpenView_21Rows_Last()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(21);
        P.OpenView();
        Log.Take();
        Moved := P.Last();
        Check('shown', '21', P.Id.Value());
        Check('log of Last', '7:', Count());
    end;

    [Test]
    procedure FnC_OpenView_25Rows_Last()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(25);
        P.OpenView();
        Log.Take();
        Moved := P.Last();
        Check('shown', '25', P.Id.Value());
        Check('log of Last', '15:', Count());
    end;

    [Test]
    procedure FnC_OpenView_39Rows_Last()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(39);
        P.OpenView();
        Log.Take();
        Moved := P.Last();
        Check('shown', '39', P.Id.Value());
        Check('log of Last', '43:', Count());
    end;

    [Test]
    procedure FnC_OpenView_40Rows_Last()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(40);
        P.OpenView();
        Log.Take();
        Moved := P.Last();
        Check('shown', '40', P.Id.Value());
        Check('log of Last', '45:', Count());
    end;

    [Test]
    procedure FnExt_OpenView_41Rows_Last()
    var
        P: TestPage "NB LL FnExt";
    begin
        Initialize(41);
        P.OpenView();
        Log.Take();
        Moved := P.Last();
        Check('shown', '41', P.Id.Value());
        Check('log of Last', '47:', Count());
    end;

    [Test]
    procedure FnExtEdit_OpenEdit_41Rows_Last()
    var
        P: TestPage "NB LL FnExtEdit";
    begin
        Initialize(41);
        P.OpenEdit();
        Log.Take();
        Moved := P.Last();
        Check('shown', '41', P.Id.Value());
        Check('log of Last', '51:', Count());
    end;

    [Test]
    procedure Plain_OpenView_40Rows_Last()
    var
        P: TestPage "NB LL NoPart";
    begin
        Initialize(40);
        P.OpenView();
        Log.Take();
        Moved := P.Last();
        Check('shown', '40', P.Id.Value());
        Check('log of Last', '23:', Count());
    end;

    [Test]
    procedure Plain_OpenView_39Rows_Last()
    var
        P: TestPage "NB LL NoPart";
    begin
        Initialize(39);
        P.OpenView();
        Log.Take();
        Moved := P.Last();
        Check('shown', '39', P.Id.Value());
        Check('log of Last', '22:', Count());
    end;

    [Test]
    procedure FnC_OpenView_41Rows_Last_Moves()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(41);
        P.OpenView();
        Log.Take();
        Moved := P.Last();
        Log.Take();
        Moved := P.Previous();
        Check('Previous shown', '40', P.Id.Value());
        Check('log of Previous', '5:', Count());
        Check('Previous value', 'v40', P.Calc.Value());
        Check('value read log', '0:', Count());
        Moved := P.Next();
        Check('Next shown', '41', P.Id.Value());
        Check('log of Next', '5:', Count());
        Moved := P.First();
        Check('First shown', '1', P.Id.Value());
        Check('log of First', '5:', Count());
        Check('First value', 'v1', P.Calc.Value());
        Check('value read log', '0:', Count());
    end;

    [Test]
    procedure FnC_OpenView_21Rows_Last_Moves()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(21);
        P.OpenView();
        Log.Take();
        Moved := P.Last();
        Log.Take();
        Moved := P.Previous();
        Check('Previous shown', '20', P.Id.Value());
        Check('log of Previous', '5:', Count());
        Check('Previous value', 'v20', P.Calc.Value());
        Check('value read log', '0:', Count());
        Moved := P.Next();
        Check('Next shown', '21', P.Id.Value());
        Check('log of Next', '5:', Count());
        Moved := P.First();
        Check('First shown', '1', P.Id.Value());
        Check('log of First', '5:', Count());
        Check('First value', 'v1', P.Calc.Value());
        Check('value read log', '0:', Count());
    end;

    [Test]
    procedure FnExt_OpenView_41Rows_Last_Moves()
    var
        P: TestPage "NB LL FnExt";
    begin
        Initialize(41);
        P.OpenView();
        Log.Take();
        Moved := P.Last();
        Log.Take();
        Moved := P.Previous();
        Check('Previous shown', '40', P.Id.Value());
        Check('log of Previous', '5:', Count());
        Check('Previous value', 'x40', P.ExtCalc.Value());
        Check('value read log', '0:', Count());
        Moved := P.Next();
        Check('Next shown', '41', P.Id.Value());
        Check('log of Next', '5:', Count());
        Moved := P.First();
        Check('First shown', '1', P.Id.Value());
        Check('log of First', '5:', Count());
        Check('First value', 'x1', P.ExtCalc.Value());
        Check('value read log', '0:', Count());
    end;

    [Test]
    procedure Plain_OpenView_39Rows_Last_Last()
    var
        P: TestPage "NB LL NoPart";
    begin
        Initialize(39);
        P.OpenView();
        Moved := P.Last();
        Log.Take();
        Moved := P.Last();
        Check('shown', '39', P.Id.Value());
        Check('log of the second Last', '0:', Count());
    end;
}
