// Each test opens and closes its host once, then opens it again and reads the first find of the part.
codeunit 54650 "PFR Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "PFR Log";

    [Test]
    procedure DocumentHost_AsksForward()
    var
        H: TestPage "PFR Doc Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        AsksForward(Log.Take());
    end;

    [Test]
    procedure ListPlusHost_AsksForward()
    var
        H: TestPage "PFR ListPlus Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        AsksForward(Log.Take());
    end;

    [Test]
    procedure CardUpdateHost_AsksForward()
    var
        H: TestPage "PFR Card Update Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        AsksForwardAfterUpdate(Log.Take());
    end;

    [Test]
    procedure DocumentCurrRecordPart_AsksForward()
    var
        H: TestPage "PFR Doc Current Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        AsksForward(Log.Take());
    end;

    [Test]
    procedure WorksheetHost_Kept()
    var
        H: TestPage "PFR Worksheet Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    [Test]
    procedure CardOtherAfterGetCode_Kept()
    var
        H: TestPage "PFR Card Code Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    [Test]
    procedure DocumentEmptyAfterGet_Kept()
    var
        H: TestPage "PFR Doc After Get Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    [Test]
    procedure DocumentAsksUpdate_Kept()
    var
        H: TestPage "PFR Doc Update Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    [Test]
    procedure ListPlusCurrRecordPart_Kept()
    var
        H: TestPage "PFR ListPlus Current Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    [Test]
    procedure DocumentTwoParts_Kept()
    var
        H: TestPage "PFR Doc Two Parts Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    [Test]
    procedure DocumentPartOverOneLoad_Kept()
    var
        H: TestPage "PFR Doc Big Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    [Test]
    procedure DocumentFilteredPart_Kept()
    var
        H: TestPage "PFR Doc Filtered Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    [Test]
    procedure DocumentReadOnlyPart_Kept()
    var
        H: TestPage "PFR Doc Read Only Part Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    [Test]
    procedure DocumentDatabasePart_Kept()
    var
        Row: Record "PFR Row";
        H: TestPage "PFR Doc Real Part Host";
    begin
        Row.DeleteAll();
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    [Test]
    procedure DocumentDatabaseHost_Kept()
    var
        Row: Record "PFR Row";
        H: TestPage "PFR Doc Real Host";
    begin
        Row.DeleteAll();
        Log.Insert(Row, 'H', 'host');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    [Test]
    procedure DocumentFactBoxPart_Kept()
    var
        H: TestPage "PFR Doc FactBox Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    [Test]
    procedure DocumentOpenEdit_Kept()
    var
        H: TestPage "PFR Doc Host";
    begin
        H.OpenEdit();
        H.Close();
        Log.Clear();
        H.OpenEdit();
        Kept(Log.Take());
    end;

    [Test]
    procedure CardUpdateOpenEdit_Kept()
    var
        H: TestPage "PFR Card Update Host";
    begin
        H.OpenEdit();
        H.Close();
        Log.Clear();
        H.OpenEdit();
        Kept(Log.Take());
    end;

    // The session's first open of this Card: no cell of this route.
    [Test]
    procedure CardUpdateFirstOpen_Kept()
    var
        H: TestPage "PFR Card Fresh Host";
    begin
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    [Test]
    procedure CodeExpressionPart_Kept()
    var
        H: TestPage "PFR Code Expr Doc Host";
    begin
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Kept(Log.Take());
    end;

    local procedure AsksForward(Got: Text)
    begin
        if not Got.StartsWith('F:=>=Yes;') then
            Error('the first find: %1', Got);
    end;

    local procedure AsksForwardAfterUpdate(Got: Text)
    begin
        if not Got.Contains('F:=>=Yes;') or Got.Contains('F:=><=') then
            Error('the finds: %1', Got);
    end;

    local procedure Kept(Got: Text)
    begin
        if not Got.Contains('F:=><=') then
            Error('the finds: %1', Got);
    end;
}
