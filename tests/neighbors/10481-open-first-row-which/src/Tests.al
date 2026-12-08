// Each test opens and closes its page once first, as the probe's cells do (corpus PR 2044), then checks the Which of the
// open's first OnFindRecord. The measured shapes expect BC's `=>`; every neighbor expects main's answer.
codeunit 79620 "NB OFR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName)
    var
        Row: Record "NB OFR Row";
    begin
        Row.DeleteAll();
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure ExpectFirstFind(Expected: Text)
    begin
        if Log.FirstFind() <> Expected then
            Error('first find %1, log %2', Log.FirstFind(), Log.Dump());
    end;

    // The warm open leaves Rec on the second row (the pinned `=>` past the first row), so it takes no assumed path itself.
    local procedure WarmList()
    var
        P: TestPage "NB OFR List";
    begin
        Log.SetMode(Mode::SecondRow);
        P.OpenView();
        P.Close();
        Log.Clear();
    end;

    local procedure WarmListIn(NewMode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName)
    begin
        WarmList();
        Log.SetMode(NewMode);
    end;

    local procedure OpenListView(NewMode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName)
    var
        P: TestPage "NB OFR List";
    begin
        WarmListIn(NewMode);
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure List_OpenView_FirstRow_Measured()
    begin
        Initialize(Mode::FirstRow);
        OpenListView(Mode::FirstRow);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenEdit_FirstRow_Measured()
    var
        P: TestPage "NB OFR List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.OpenEdit();
        P.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_TrappedPageRun_FirstRow_Measured()
    var
        P: TestPage "NB OFR List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.Trap();
        Page.Run(Page::"NB OFR List");
        P.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure List_StaticRunModal_FirstRow_Measured()
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        Page.RunModal(Page::"NB OFR List");
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure CardHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Card Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    // Pinned `=>` past the first row (AiListOrderTests.al:871): main and head alike.
    [Test]
    procedure List_OpenView_SecondRow()
    begin
        Initialize(Mode::SecondRow);
        OpenListView(Mode::SecondRow);
        ExpectFirstFind('F:=>=Yes');
    end;

    // Rec on the first row by Get: measured (corpus PR 2044 List_OpenView_GetFirstRow).
    [Test]
    procedure List_OpenView_GetFirstRow_Measured()
    begin
        Initialize(Mode::GetFirst);
        OpenListView(Mode::GetFirst);
        ExpectFirstFind('F:=>=Yes');
    end;

    // The first row of a view SetRange filtered on the primary key field: measured (corpus PR 2044 List_OpenView_FilteredFirstRow).
    [Test]
    procedure List_OpenView_FilteredFirstRow_Measured()
    begin
        Initialize(Mode::Filtered);
        OpenListView(Mode::Filtered);
        ExpectFirstFind('F:=>=Yes');
    end;

    // The first row of a view filtered on another field: not measured, main's `=><`.
    [Test]
    procedure List_OpenView_FilteredByNameFirstRow()
    begin
        Initialize(Mode::FilteredByName);
        OpenListView(Mode::FilteredByName);
        ExpectFirstFind('F:=><=Yes');
    end;

    // The first row in another key: not measured, main's `=><`.
    [Test]
    procedure List_OpenView_OtherKeyFirstRow()
    begin
        Initialize(Mode::OtherKey);
        OpenListView(Mode::OtherKey);
        ExpectFirstFind('F:=><=Yes');
    end;

    // No warm open first: the first open of a page in the session asks `=>` too (corpus PR 2044 List_OpenView_FirstRow_NoWarmOpen).
    [Test]
    procedure List_OpenView_FirstRow_NoWarmOpen()
    var
        P: TestPage "NB OFR List";
    begin
        Initialize(Mode::FirstRow);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    // A filter the test sets after the open lands the page again: not the open's read, main's `=><`.
    [Test]
    procedure List_FilterAfterOpen_FirstRow()
    var
        P: TestPage "NB OFR List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.OpenView();
        Log.Clear();
        P.Filter.SetFilter("No.", 'R1..R3');
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure ListNoNext_OpenView_FirstRow()
    var
        P: TestPage "NB OFR List NoNext";
    begin
        Initialize(Mode::FirstRow);
        P.OpenView();
        P.Close();
        Log.Clear();
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // A database source with no filter: measured (corpus PR 2044 RealList_OpenView_FirstRow).
    [Test]
    procedure RealList_OpenView_FirstRow_Measured()
    begin
        OpenRealList(Mode::FirstRow);
        ExpectFirstFind('F:=>=Yes');
    end;

    // A database source SetRange filtered on the primary key field: not measured (only the temporary one is), main's `=><`.
    [Test]
    procedure RealList_OpenView_FilteredFirstRow()
    begin
        OpenRealList(Mode::Filtered);
        ExpectFirstFind('F:=><=Yes');
    end;

    local procedure OpenRealList(NewMode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName)
    var
        Row: Record "NB OFR Row";
        P: TestPage "NB OFR Real List";
    begin
        Initialize(Mode::SecondRow);
        Log.InsertRows(Row);
        P.OpenView();
        P.Close();
        Log.Clear();
        Log.SetMode(NewMode);
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure ExtendedList_OpenView_FirstRow()
    var
        P: TestPage "NB OFR Extended List";
    begin
        Initialize(Mode::FirstRow);
        P.OpenView();
        P.Close();
        Log.Clear();
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure List_PageVariableRunModal_FirstRow()
    var
        L: Page "NB OFR List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        L.RunModal();
        ExpectFirstFind('F:=><=Yes');
    end;

    // A list page variable in lookup mode is asked `=>` on main already (corpus:"LT QG GoToKey Next Call").
    [Test]
    [HandlerFunctions('ListModal')]
    procedure List_LookupMode_FirstRow()
    var
        L: Page "NB OFR List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        L.LookupMode(true);
        L.RunModal();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure CardHost_OpenEdit_PartFirstRow()
    var
        H: TestPage "NB OFR Card Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenEdit();
        H.Close();
        Log.Clear();
        H.OpenEdit();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure DocHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Doc Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure LinkedHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Linked Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [ModalPageHandler]
    procedure ListModal(var P: TestPage "NB OFR List")
    begin
    end;
}
