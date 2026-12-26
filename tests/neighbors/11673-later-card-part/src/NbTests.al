codeunit 60000 "NB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "NB Row";
        Log: Codeunit "NB Log";

    local procedure Initialize()
    var
        Line: Record "NB Line";
    begin
        Row.Reset();
        Row.DeleteAll();
        Line.DeleteAll();
        Row."No." := 'ROW';
        Row.Insert();
        Log.Take();
    end;

    local procedure Check(Want: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('asked %1, not %2', Got, Want);
    end;

    [Test]
    procedure Cards_OpenEdit()
    var
        Host: TestPage "NB Host 0";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=>);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure Cards_OpenView()
    var
        Host: TestPage "NB Host 1";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=>);';
        Host.OpenView();
        Check(Want);
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('Handler2')]
    procedure Cards_RunModalWithRecord()
    var
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=>);';
        Row.SetRecFilter();
        Page.RunModal(Page::"NB Host 2", Row);
        Check(Want);
    end;

    [Test]
    [HandlerFunctions('Handler2')]
    procedure Cards_RunModalWithField()
    var
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Row.SetRecFilter();
        Page.RunModal(Page::"NB Host 2", Row, Row."No.");
        Check(Want);
    end;

    [ModalPageHandler]
    procedure Handler2(var Host: TestPage "NB Host 2")
    begin
    end;

    [Test]
    procedure Cards_OneCard()
    var
        Host: TestPage "NB Host 3";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=>);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure Lists_OpenEdit()
    var
        Host: TestPage "NB Host 4";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=>);coded(=>);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure Lists_OpenView()
    var
        Host: TestPage "NB Host 5";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);coded(=><);';
        Host.OpenView();
        Check(Want);
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('Handler6')]
    procedure Lists_RunModalWithRecord()
    var
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);coded(=><);';
        Row.SetRecFilter();
        Page.RunModal(Page::"NB Host 6", Row);
        Check(Want);
    end;

    [ModalPageHandler]
    procedure Handler6(var Host: TestPage "NB Host 6")
    begin
    end;

    [Test]
    procedure CardsAndLists()
    var
        Host: TestPage "NB Host 7";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);coded(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure ListsAndCards()
    var
        Host: TestPage "NB Host 8";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);coded(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('Handler9')]
    procedure Cards_RunModalWithoutRecord()
    var
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Page.RunModal(Page::"NB Host 9");
        Check(Want);
    end;

    [ModalPageHandler]
    procedure Handler9(var Host: TestPage "NB Host 9")
    begin
    end;

    [Test]
    procedure Cards_TrapRun()
    var
        Host: TestPage "NB Host 10";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.Trap();
        Page.Run(Page::"NB Host 10", Row);
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure Cards_OpenNew()
    var
        Host: TestPage "NB Host 11";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenNew();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure Cards_NoHostRow()
    var
        Host: TestPage "NB Host 12";
        Want: Text;
    begin
        Initialize();
        Row.DeleteAll();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure NoAddedPart()
    var
        Host: TestPage "NB Host 13";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure CardShownField()
    var
        Host: TestPage "NB Host 14";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure CardWithOnOpenPage()
    var
        Host: TestPage "NB Host 15";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure CardsBeforeLines()
    var
        Host: TestPage "NB Host 16";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesNotExtended()
    var
        Host: TestPage "NB Host 17";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure CardHost()
    var
        Host: TestPage "NB Host 18";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure HostOwnTrigger()
    var
        Host: TestPage "NB Host 19";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure HostRecField()
    var
        Host: TestPage "NB Host 20";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure HostCodeCallsLines()
    var
        Host: TestPage "NB Host 21";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure HostCodeUpdates()
    var
        Host: TestPage "NB Host 22";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesFiltered()
    var
        Host: TestPage "NB Host 23";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesTrueWithoutFind()
    var
        Host: TestPage "NB Host 24";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure Cards_AutoFormatColumn()
    var
        Host: TestPage "NB Host 25";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=>);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesColumnOtherProperty()
    var
        Host: TestPage "NB Host 26";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesOpenWritesDatabase()
    var
        Host: TestPage "NB Host 27";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesSubscribed()
    var
        Host: TestPage "NB Host 28";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure HostSubscribed()
    var
        Host: TestPage "NB Host 29";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure CardActionVisible()
    var
        Host: TestPage "NB Host 30";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure CardWithoutVisible()
    var
        Host: TestPage "NB Host 31";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure HostFieldProperty()
    var
        Host: TestPage "NB Host 32";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesDescending()
    var
        Host: TestPage "NB Host 33";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesMarked()
    var
        Host: TestPage "NB Host 34";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesOffStoredRow()
    var
        Host: TestPage "NB Host 35";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure CardExtended()
    var
        Host: TestPage "NB Host 36";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure CardPropertyValue()
    var
        Host: TestPage "NB Host 37";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure CardSubscribed()
    var
        Host: TestPage "NB Host 38";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure CardPartLinked()
    var
        Host: TestPage "NB Host 39";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesOnLastRow()
    var
        Host: TestPage "NB Host 40";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure Cards_InFactBoxes()
    var
        Host: TestPage "NB Host 41";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure Lists_InFactBoxes()
    var
        Host: TestPage "NB Host 42";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure HostNotEditable()
    var
        Host: TestPage "NB Host 43";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure HostNotEditableByCode()
    var
        Host: TestPage "NB Host 44";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure HostSourceTableView()
    var
        Host: TestPage "NB Host 45";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure HostFilteredByCode()
    var
        Host: TestPage "NB Host 46";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure HostSystemPart()
    var
        Host: TestPage "NB Host 47";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesCodeUpdatesAtOpen()
    var
        Host: TestPage "NB Host 48";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesExtensionUpdatesAtOpen()
    var
        Host: TestPage "NB Host 49";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('Handler2')]
    procedure Cards_RunModalFilteredRecord()
    var
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Row.SetFilter("No.", 'ROW|X');
        Page.RunModal(Page::"NB Host 2", Row);
        Check(Want);
    end;

    [Test]
    procedure HostCodeSetsEditableTrue()
    var
        Host: TestPage "NB Host 50";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesEditableTrueAtOpen()
    var
        Host: TestPage "NB Host 51";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure LinesExtensionEditableTrueAtOpen()
    var
        Host: TestPage "NB Host 52";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('Handler2')]
    procedure Cards_RunModalUnfilteredRecord()
    var
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Page.RunModal(Page::"NB Host 2", Row);
        Check(Want);
    end;
}
