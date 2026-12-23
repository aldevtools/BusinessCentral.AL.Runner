codeunit 50110 "BVP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Rows: 1 Open E 10, 2 Posted D 20, 3 Posted C 30, 4 Open B 40, 5 Posted A 50. Lines: two per row, the amounts Id and 100.
    local procedure Seed()
    var
        Row: Record "BVP Row";
        Line: Record "BVP Line";
        i: Integer;
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        for i := 1 to 5 do begin
            Row.Init();
            Row.Id := i;
            Row.Name := CopyStr('EDCBA', i, 1);
            if i in [2, 3, 5] then
                Row.Status := Row.Status::Posted
            else
                Row.Status := Row.Status::Open;
            Row.Amount := i * 10;
            Row.Doc := 'D' + Format(i);
            Row.Insert();
            Line.Init();
            Line."Row Id" := i;
            Line."Line No." := 1;
            Line.Amount := i;
            Line.Insert();
            Line."Line No." := 2;
            Line.Amount := 100;
            Line.Insert();
        end;
    end;

    // Fails with the reading when it is not Business Central's.
    local procedure Check(Cell: Text; Reading: Text)
    var
        Expected: Codeunit "BVP Expected";
    begin
        if Reading <> Expected.Get(Cell) then
            Error('OBS %1', Reading);
    end;

    [Test]
    procedure Loaded_Codeunit_Key()
    var
        Caller: Codeunit "BVP Caller";
        Reading: Text;
    begin
        Seed();
        Caller.HandLocal('Key', '', Reading);
        Check('Loaded_Codeunit_Key', Reading);
    end;

    [Test]
    procedure Loaded_Codeunit_Range()
    var
        Caller: Codeunit "BVP Caller";
        Reading: Text;
    begin
        Seed();
        Caller.HandLocal('Range', '', Reading);
        Check('Loaded_Codeunit_Range', Reading);
    end;

    [Test]
    procedure Loaded_Codeunit_CalcFields()
    var
        Caller: Codeunit "BVP Caller";
        Reading: Text;
    begin
        Seed();
        Caller.HandLocal('CalcFields', '', Reading);
        Check('Loaded_Codeunit_CalcFields', Reading);
    end;

    [Test]
    procedure Loaded_Codeunit_Count()
    var
        Caller: Codeunit "BVP Caller";
        Reading: Text;
    begin
        Seed();
        Caller.HandLocal('Count', '', Reading);
        Check('Loaded_Codeunit_Count', Reading);
    end;

    [Test]
    procedure Loaded_Codeunit_Filters()
    var
        Caller: Codeunit "BVP Caller";
        Reading: Text;
    begin
        Seed();
        Caller.HandLocal('Filters', '', Reading);
        Check('Loaded_Codeunit_Filters', Reading);
    end;

    [Test]
    procedure Loaded_Codeunit_Event()
    var
        Caller: Codeunit "BVP Caller";
        Reading: Text;
    begin
        Seed();
        Caller.HandLocal('Event', '', Reading);
        Check('Loaded_Codeunit_Event', Reading);
    end;

    [Test]
    procedure Loaded_TableRec_Key()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Tools.LoadedLoop(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRec('Key', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Loaded_TableRec_Key', Reading);
    end;

    [Test]
    procedure Loaded_TableRec_Range()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Tools.LoadedLoop(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRec('Range', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Loaded_TableRec_Range', Reading);
    end;

    [Test]
    procedure Loaded_TableRec_CalcFields()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Tools.LoadedLoop(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRec('CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Loaded_TableRec_CalcFields', Reading);
    end;

    [Test]
    procedure Loaded_TableRec_Count()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Tools.LoadedLoop(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRec('Count', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Loaded_TableRec_Count', Reading);
    end;

    [Test]
    procedure Loaded_TableRec_Filters()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Tools.LoadedLoop(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRec('Filters', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Loaded_TableRec_Filters', Reading);
    end;

    [Test]
    procedure Loaded_TableRec_Event()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Tools.LoadedLoop(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRec('Event', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Loaded_TableRec_Event', Reading);
    end;

    [Test]
    procedure Loaded_TableLocal_Key()
    var
        Row: Record "BVP Row";
        Reading: Text;
    begin
        Seed();
        Row.HandLocal('Key', '', Reading);
        Check('Loaded_TableLocal_Key', Reading);
    end;

    [Test]
    procedure Loaded_TableLocal_Range()
    var
        Row: Record "BVP Row";
        Reading: Text;
    begin
        Seed();
        Row.HandLocal('Range', '', Reading);
        Check('Loaded_TableLocal_Range', Reading);
    end;

    [Test]
    procedure Loaded_TableLocal_CalcFields()
    var
        Row: Record "BVP Row";
        Reading: Text;
    begin
        Seed();
        Row.HandLocal('CalcFields', '', Reading);
        Check('Loaded_TableLocal_CalcFields', Reading);
    end;

    [Test]
    procedure Loaded_TableLocal_Count()
    var
        Row: Record "BVP Row";
        Reading: Text;
    begin
        Seed();
        Row.HandLocal('Count', '', Reading);
        Check('Loaded_TableLocal_Count', Reading);
    end;

    [Test]
    procedure Loaded_TableLocal_Filters()
    var
        Row: Record "BVP Row";
        Reading: Text;
    begin
        Seed();
        Row.HandLocal('Filters', '', Reading);
        Check('Loaded_TableLocal_Filters', Reading);
    end;

    [Test]
    procedure Loaded_TableLocal_Event()
    var
        Row: Record "BVP Row";
        Reading: Text;
    begin
        Seed();
        Row.HandLocal('Event', '', Reading);
        Check('Loaded_TableLocal_Event', Reading);
    end;

    [Test]
    procedure Loaded_Page_Key()
    var
        CallerPage: Page "BVP Page";
        Reading: Text;
    begin
        Seed();
        CallerPage.HandLocal('Key', '', Reading);
        Check('Loaded_Page_Key', Reading);
    end;

    [Test]
    procedure Loaded_Page_Range()
    var
        CallerPage: Page "BVP Page";
        Reading: Text;
    begin
        Seed();
        CallerPage.HandLocal('Range', '', Reading);
        Check('Loaded_Page_Range', Reading);
    end;

    [Test]
    procedure Loaded_Page_CalcFields()
    var
        CallerPage: Page "BVP Page";
        Reading: Text;
    begin
        Seed();
        CallerPage.HandLocal('CalcFields', '', Reading);
        Check('Loaded_Page_CalcFields', Reading);
    end;

    [Test]
    procedure Loaded_Page_Count()
    var
        CallerPage: Page "BVP Page";
        Reading: Text;
    begin
        Seed();
        CallerPage.HandLocal('Count', '', Reading);
        Check('Loaded_Page_Count', Reading);
    end;

    [Test]
    procedure Loaded_Page_Filters()
    var
        CallerPage: Page "BVP Page";
        Reading: Text;
    begin
        Seed();
        CallerPage.HandLocal('Filters', '', Reading);
        Check('Loaded_Page_Filters', Reading);
    end;

    [Test]
    procedure Loaded_Page_Event()
    var
        CallerPage: Page "BVP Page";
        Reading: Text;
    begin
        Seed();
        CallerPage.HandLocal('Event', '', Reading);
        Check('Loaded_Page_Event', Reading);
    end;

    [Test]
    procedure Loaded_Report_Key()
    var
        CallerReport: Report "BVP Report";
        Reading: Text;
    begin
        Seed();
        CallerReport.HandLocal('Key', '', Reading);
        Check('Loaded_Report_Key', Reading);
    end;

    [Test]
    procedure Loaded_Report_Range()
    var
        CallerReport: Report "BVP Report";
        Reading: Text;
    begin
        Seed();
        CallerReport.HandLocal('Range', '', Reading);
        Check('Loaded_Report_Range', Reading);
    end;

    [Test]
    procedure Loaded_Report_CalcFields()
    var
        CallerReport: Report "BVP Report";
        Reading: Text;
    begin
        Seed();
        CallerReport.HandLocal('CalcFields', '', Reading);
        Check('Loaded_Report_CalcFields', Reading);
    end;

    [Test]
    procedure Loaded_Report_Count()
    var
        CallerReport: Report "BVP Report";
        Reading: Text;
    begin
        Seed();
        CallerReport.HandLocal('Count', '', Reading);
        Check('Loaded_Report_Count', Reading);
    end;

    [Test]
    procedure Loaded_Report_Filters()
    var
        CallerReport: Report "BVP Report";
        Reading: Text;
    begin
        Seed();
        CallerReport.HandLocal('Filters', '', Reading);
        Check('Loaded_Report_Filters', Reading);
    end;

    [Test]
    procedure Loaded_Report_Event()
    var
        CallerReport: Report "BVP Report";
        Reading: Text;
    begin
        Seed();
        CallerReport.HandLocal('Event', '', Reading);
        Check('Loaded_Report_Event', Reading);
    end;

    [Test]
    procedure Loaded_TableExt_Key()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Tools.LoadedLoop(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRecExt('Key', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Loaded_TableExt_Key', Reading);
    end;

    [Test]
    procedure Loaded_TableExt_Range()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Tools.LoadedLoop(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRecExt('Range', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Loaded_TableExt_Range', Reading);
    end;

    [Test]
    procedure Loaded_TableExt_CalcFields()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Tools.LoadedLoop(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRecExt('CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Loaded_TableExt_CalcFields', Reading);
    end;

    [Test]
    procedure Loaded_TableExt_Count()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Tools.LoadedLoop(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRecExt('Count', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Loaded_TableExt_Count', Reading);
    end;

    [Test]
    procedure Loaded_TableExt_Filters()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Tools.LoadedLoop(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRecExt('Filters', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Loaded_TableExt_Filters', Reading);
    end;

    [Test]
    procedure Loaded_TableExt_Event()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Tools.LoadedLoop(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRecExt('Event', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Loaded_TableExt_Event', Reading);
    end;

    [Test]
    procedure Loaded_CodeunitGlobal_Key()
    var
        Caller: Codeunit "BVP Caller";
        Reading: Text;
    begin
        Seed();
        Caller.HandGlobal('Key', '', Reading);
        Check('Loaded_CodeunitGlobal_Key', Reading);
    end;

    [Test]
    procedure Loaded_OtherTable_Key()
    var
        Other: Record "BVP Other";
        Reading: Text;
    begin
        Seed();
        Other.HandLocal('Key', '', Reading);
        Check('Loaded_OtherTable_Key', Reading);
    end;

    [Test]
    procedure Loaded_PageRec_Key()
    var
        CallerPage: Page "BVP Page";
        Reading: Text;
    begin
        Seed();
        CallerPage.HandRec('Key', '', Reading);
        Check('Loaded_PageRec_Key', Reading);
    end;

    [Test]
    procedure Iso_Default_TwoFilters()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Callee: Codeunit "BVP Callee";
        Reading: Text;
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.ReadIsolation(IsolationLevel::Default);
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_Default_TwoFilters', Reading);
    end;

    [Test]
    procedure Iso_ReadCommitted_TwoFilters()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Callee: Codeunit "BVP Callee";
        Reading: Text;
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_ReadCommitted_TwoFilters', Reading);
    end;

    [Test]
    procedure Iso_UpdLock_TwoFilters()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Callee: Codeunit "BVP Callee";
        Reading: Text;
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_UpdLock_TwoFilters', Reading);
    end;

    [Test]
    procedure Iso_RepeatableRead_TwoFilters()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Callee: Codeunit "BVP Callee";
        Reading: Text;
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.ReadIsolation(IsolationLevel::RepeatableRead);
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_RepeatableRead_TwoFilters', Reading);
    end;

    [Test]
    procedure Iso_ReadUncommitted_TwoFilters()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Callee: Codeunit "BVP Callee";
        Reading: Text;
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.ReadIsolation(IsolationLevel::ReadUncommitted);
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_ReadUncommitted_TwoFilters', Reading);
    end;

    [Test]
    procedure Iso_UpdLock_NoFilter()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Callee: Codeunit "BVP Callee";
        Reading: Text;
    begin
        Seed();
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_UpdLock_NoFilter', Reading);
    end;

    [Test]
    procedure Iso_ReadUncommitted_NoFilter()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Callee: Codeunit "BVP Callee";
        Reading: Text;
    begin
        Seed();
        Row.ReadIsolation(IsolationLevel::ReadUncommitted);
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_ReadUncommitted_NoFilter', Reading);
    end;

    [Test]
    procedure Iso_UpdLock_OneFilter()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Callee: Codeunit "BVP Callee";
        Reading: Text;
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_UpdLock_OneFilter', Reading);
    end;

    [Test]
    procedure Iso_UpdLock_TableProcedure()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Callee: Codeunit "BVP Callee";
        Reading: Text;
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.SetLevel('UpdLock');
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_UpdLock_TableProcedure', Reading);
    end;

    [Test]
    procedure Iso_LockTable_NoFilter()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Callee: Codeunit "BVP Callee";
        Reading: Text;
    begin
        Seed();
        Row.LockTable();
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_LockTable_NoFilter', Reading);
    end;

    [Test]
    procedure Iso_LockTable_TwoFilters()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Callee: Codeunit "BVP Callee";
        Reading: Text;
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.LockTable();
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_LockTable_TwoFilters', Reading);
    end;

    [Test]
    procedure Iso_UpdLock_CopyOfCopy()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Callee: Codeunit "BVP Callee";
        Reading: Text;
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.TakeAndPassOn(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_UpdLock_CopyOfCopy', Reading);
    end;

    [Test]
    procedure Iso_UpdLock_ByVar()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Tools.UseCopy(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_UpdLock_ByVar', Reading);
    end;

    [Test]
    procedure Iso_UpdLock_TableCallee()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.TakeInTable(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_UpdLock_TableCallee', Reading);
    end;

    [Test]
    procedure Iso_UpdLock_EventSubscriber()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Tools.OnHandByValue(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_UpdLock_EventSubscriber', Reading);
    end;

    [Test]
    procedure Iso_UpdLock_Temporary()
    var
        Row: Record "BVP Row" temporary;
        Tools: Codeunit "BVP Tools";
        Callee: Codeunit "BVP Callee";
        Reading: Text;
    begin
        Seed();
        Row.Id := 7;
        Row.Name := 'C';
        Row.Status := Row.Status::Posted;
        Row.Amount := 70;
        Row.Insert();
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Row.FindFirst();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('Iso_UpdLock_Temporary', Reading);
    end;

    [Test]
    procedure IsoLoaded_Codeunit_Key()
    var
        Caller: Codeunit "BVP Caller";
        Reading: Text;
    begin
        Seed();
        Caller.HandLocal('Key', 'UpdLock', Reading);
        Check('IsoLoaded_Codeunit_Key', Reading);
    end;

    [Test]
    procedure IsoLoaded_TableRec_Key()
    var
        Row: Record "BVP Row";
        Tools: Codeunit "BVP Tools";
        Reading: Text;
    begin
        Seed();
        Tools.LoadedLoop(Row, 'UpdLock');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRec('Key', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Check('IsoLoaded_TableRec_Key', Reading);
    end;

    [Test]
    procedure IsoLoaded_Page_Key()
    var
        CallerPage: Page "BVP Page";
        Reading: Text;
    begin
        Seed();
        CallerPage.HandLocal('Key', 'UpdLock', Reading);
        Check('IsoLoaded_Page_Key', Reading);
    end;

    [Test]
    procedure IsoLoaded_Report_Key()
    var
        CallerReport: Report "BVP Report";
        Reading: Text;
    begin
        Seed();
        CallerReport.HandLocal('Key', 'UpdLock', Reading);
        Check('IsoLoaded_Report_Key', Reading);
    end;
}
