codeunit 50110 "BVR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed()
    var
        Row: Record "BVR Row";
        Line: Record "BVR Line";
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

    local procedure SeedTemp(var Row: Record "BVR Row" temporary)
    begin
        Seed();
        Row.Id := 6;
        Row.Name := 'F';
        Row.Status := Row.Status::Open;
        Row.Amount := 60;
        Row.Insert();
        Row.Id := 7;
        Row.Name := 'C';
        Row.Status := Row.Status::Posted;
        Row.Amount := 70;
        Row.Insert();
        Row.Id := 8;
        Row.Name := 'B';
        Row.Amount := 80;
        Row.Insert();
    end;

    // Fails with the reading when it is not Business Central's.
    local procedure Show(Reading: Text)
    var
        Expected: Codeunit "BVR Expected";
    begin
        if Reading.TrimEnd(' ') <> Expected.Get(Cell) then
            Error('OBS %1', Reading);
    end;

    local procedure TempParam(Level: Text; Filtered: Boolean; Loaded: Boolean)
    var
        Row: Record "BVR Row" temporary;
        Tools: Codeunit "BVR Tools";
        Callee: Codeunit "BVR Callee";
        Reading: Text;
    begin
        SeedTemp(Row);
        if Filtered then begin
            Row.SetRange(Status, Row.Status::Posted);
            Row.SetRange(Name, 'A', 'C');
        end;
        if Loaded then
            Row.SetLoadFields(Doc);
        Tools.SetLevel(Row, Level);
        Row.FindLast();
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.TakeTemp(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Show(Reading);
    end;

    [Test]
    procedure TempParam_Default()
    begin
        Cell := 'TempParam_Default';
        TempParam('', true, false);
    end;

    [Test]
    procedure TempParam_UpdLock()
    begin
        Cell := 'TempParam_UpdLock';
        TempParam('UpdLock', true, false);
    end;

    [Test]
    procedure TempParam_UpdLock_NoFilter()
    begin
        Cell := 'TempParam_UpdLock_NoFilter';
        TempParam('UpdLock', false, false);
    end;

    [Test]
    procedure TempParam_Loaded()
    begin
        Cell := 'TempParam_Loaded';
        TempParam('', true, true);
    end;

    [Test]
    procedure TempParam_Loaded_UpdLock()
    begin
        Cell := 'TempParam_Loaded_UpdLock';
        TempParam('UpdLock', true, true);
    end;

    local procedure VariantCell(Level: Text; Loaded: Boolean; How: Text)
    var
        Row: Record "BVR Row";
        Ref: RecordRef;
        Tools: Codeunit "BVR Tools";
        Callee: Codeunit "BVR Callee";
        Reading: Text;
    begin
        Seed();
        if Loaded then
            Tools.LoadedLoop(Row, Level)
        else
            Tools.Prepare(Row, Level);
        Reading := 'before ' + Tools.State(Row) + ' | ';
        case How of
            'Ref':
                Callee.TakeVariant(Row, Reading);
            'Assign':
                Callee.TakeVariantAssign(Row, Reading);
            'On':
                Callee.TakeVariantOn(Row, Reading);
            'Direct':
                begin
                    Ref.GetTable(Row);
                    Reading += 'ref ' + Tools.RefState(Ref);
                end;
        end;
        Reading += ' | after ' + Tools.State(Row);
        Show(Reading);
    end;

    [Test]
    procedure Variant_Ref_Default()
    begin
        Cell := 'Variant_Ref_Default';
        VariantCell('', false, 'Ref');
    end;

    [Test]
    procedure Variant_Ref_UpdLock()
    begin
        Cell := 'Variant_Ref_UpdLock';
        VariantCell('UpdLock', false, 'Ref');
    end;

    [Test]
    procedure Variant_Ref_Loaded()
    begin
        Cell := 'Variant_Ref_Loaded';
        VariantCell('', true, 'Ref');
    end;

    [Test]
    procedure Variant_Ref_Loaded_UpdLock()
    begin
        Cell := 'Variant_Ref_Loaded_UpdLock';
        VariantCell('UpdLock', true, 'Ref');
    end;

    [Test]
    procedure Variant_Assign_UpdLock()
    begin
        Cell := 'Variant_Assign_UpdLock';
        VariantCell('UpdLock', false, 'Assign');
    end;

    [Test]
    procedure Variant_PassedOn_UpdLock()
    begin
        Cell := 'Variant_PassedOn_UpdLock';
        VariantCell('UpdLock', false, 'On');
    end;

    [Test]
    procedure Variant_Direct_UpdLock()
    begin
        Cell := 'Variant_Direct_UpdLock';
        VariantCell('UpdLock', false, 'Direct');
    end;

    local procedure Callee_Cell(Kind: Text; Level: Text; Loaded: Boolean)
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
        Impl: Codeunit "BVR Impl";
        CalleePage: Page "BVR Page";
        CalleeReport: Report "BVR Report";
        Taker: Interface "BVR Taker";
        Reading: Text;
    begin
        Seed();
        if Loaded then
            Tools.LoadedLoop(Row, Level)
        else
            Tools.Prepare(Row, Level);
        Reading := 'before ' + Tools.State(Row) + ' | ';
        case Kind of
            'Interface':
                begin
                    Taker := Impl;
                    Taker.Take(Row, Tools.UseFor(Loaded), Reading);
                end;
            'Page':
                CalleePage.Take(Row, Tools.UseFor(Loaded), Reading);
            'Report':
                CalleeReport.Take(Row, Tools.UseFor(Loaded), Reading);
            'Table':
                Row.TakeInTable(Row, Tools.UseFor(Loaded), Reading);
            'TableExt':
                Row.TakeInExt(Row, Tools.UseFor(Loaded), Reading);
        end;
        Reading += ' | after ' + Tools.State(Row);
        Show(Reading);
    end;

    [Test]
    procedure Interface_Default()
    begin
        Cell := 'Interface_Default';
        Callee_Cell('Interface', '', false);
    end;

    [Test]
    procedure Interface_UpdLock()
    begin
        Cell := 'Interface_UpdLock';
        Callee_Cell('Interface', 'UpdLock', false);
    end;

    [Test]
    procedure Interface_Loaded()
    begin
        Cell := 'Interface_Loaded';
        Callee_Cell('Interface', '', true);
    end;

    [Test]
    procedure Interface_Loaded_UpdLock()
    begin
        Cell := 'Interface_Loaded_UpdLock';
        Callee_Cell('Interface', 'UpdLock', true);
    end;

    [Test]
    procedure PageCallee_UpdLock()
    begin
        Cell := 'PageCallee_UpdLock';
        Callee_Cell('Page', 'UpdLock', false);
    end;

    [Test]
    procedure PageCallee_Loaded()
    begin
        Cell := 'PageCallee_Loaded';
        Callee_Cell('Page', '', true);
    end;

    [Test]
    procedure ReportCallee_UpdLock()
    begin
        Cell := 'ReportCallee_UpdLock';
        Callee_Cell('Report', 'UpdLock', false);
    end;

    [Test]
    procedure ReportCallee_Loaded()
    begin
        Cell := 'ReportCallee_Loaded';
        Callee_Cell('Report', '', true);
    end;

    [Test]
    procedure TableCallee_Loaded()
    begin
        Cell := 'TableCallee_Loaded';
        Callee_Cell('Table', '', true);
    end;

    [Test]
    procedure TableExtCallee_UpdLock()
    begin
        Cell := 'TableExtCallee_UpdLock';
        Callee_Cell('TableExt', 'UpdLock', false);
    end;

    [Test]
    procedure TableExtCallee_Loaded()
    begin
        Cell := 'TableExtCallee_Loaded';
        Callee_Cell('TableExt', '', true);
    end;

    [Test]
    procedure TableRecCaller_UpdLock()
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
        Reading: Text;
    begin
        Cell := 'TableRecCaller_UpdLock';
        Seed();
        Tools.Prepare(Row, 'UpdLock');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRec('CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Show(Reading);
    end;

    [Test]
    procedure TableExtCaller_UpdLock()
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
        Reading: Text;
    begin
        Cell := 'TableExtCaller_UpdLock';
        Seed();
        Tools.Prepare(Row, 'UpdLock');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRecExt('CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Show(Reading);
    end;

    [Test]
    procedure TableExtCaller_Loaded_UpdLock()
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
        Reading: Text;
    begin
        Cell := 'TableExtCaller_Loaded_UpdLock';
        Seed();
        Tools.LoadedLoop(Row, 'UpdLock');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.HandRecExt('Key', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Show(Reading);
    end;

    [Test]
    procedure PageCaller_UpdLock()
    var
        CallerPage: Page "BVR Page";
        Reading: Text;
    begin
        Cell := 'PageCaller_UpdLock';
        Seed();
        CallerPage.HandLocal('UpdLock', Reading);
        Show(Reading);
    end;

    [Test]
    procedure PageRecCaller_UpdLock()
    var
        CallerPage: Page "BVR Page";
        Reading: Text;
    begin
        Cell := 'PageRecCaller_UpdLock';
        Seed();
        CallerPage.HandRec('UpdLock', Reading);
        Show(Reading);
    end;

    [Test]
    procedure ReportCaller_UpdLock()
    var
        CallerReport: Report "BVR Report";
        Reading: Text;
    begin
        Cell := 'ReportCaller_UpdLock';
        Seed();
        CallerReport.HandLocal('UpdLock', Reading);
        Show(Reading);
    end;

    local procedure OwnTable(How: Text; Level: Text; Loaded: Boolean)
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
        Reading: Text;
    begin
        Seed();
        case How of
            'Own':
                Row.LocalToOwnTable(Level, Loaded, Reading);
            'Codeunit':
                Row.LocalToCodeunit(Level, Loaded, Reading);
            'Rec':
                begin
                    if Loaded then
                        Tools.LoadedLoop(Row, Level)
                    else
                        Tools.Prepare(Row, Level);
                    Reading := 'before ' + Tools.State(Row) + ' | ';
                    Row.HandRecToOwnLocal(Tools.UseFor(Loaded), Reading);
                    Reading += ' | after ' + Tools.State(Row);
                end;
        end;
        Show(Reading);
    end;

    [Test]
    procedure OwnTableLocal_ToOwn_UpdLock()
    begin
        Cell := 'OwnTableLocal_ToOwn_UpdLock';
        OwnTable('Own', 'UpdLock', false);
    end;

    [Test]
    procedure OwnTableLocal_ToOwn_Loaded_UpdLock()
    begin
        Cell := 'OwnTableLocal_ToOwn_Loaded_UpdLock';
        OwnTable('Own', 'UpdLock', true);
    end;

    [Test]
    procedure OwnTableLocal_ToCodeunit_UpdLock()
    begin
        Cell := 'OwnTableLocal_ToCodeunit_UpdLock';
        OwnTable('Codeunit', 'UpdLock', false);
    end;

    [Test]
    procedure OwnTableLocal_ToCodeunit_Loaded_UpdLock()
    begin
        Cell := 'OwnTableLocal_ToCodeunit_Loaded_UpdLock';
        OwnTable('Codeunit', 'UpdLock', true);
    end;

    [Test]
    procedure OwnTableRec_ToOwn_UpdLock()
    begin
        Cell := 'OwnTableRec_ToOwn_UpdLock';
        OwnTable('Rec', 'UpdLock', false);
    end;

    local procedure DataItem(Use: Text; Level: Text; Loaded: Boolean)
    var
        Log: Codeunit "BVR Log";
        CallerReport: Report "BVR Report";
    begin
        Seed();
        Log.Start(Use, Level, Loaded);
        CallerReport.Run();
        Show(Log.Get());
    end;

    [Test]
    procedure DataItem_Own_Plain_Key()
    begin
        Cell := 'DataItem_Own_Plain_Key';
        DataItemOwn('', false);
    end;

    [Test]
    procedure DataItem_Own_Plain_UpdLock_Key()
    begin
        Cell := 'DataItem_Own_Plain_UpdLock_Key';
        DataItemOwn('UpdLock', false);
    end;

    [Test]
    procedure DataItem_Own_Loaded_Key()
    begin
        Cell := 'DataItem_Own_Loaded_Key';
        DataItemOwn('', true);
    end;

    [Test]
    procedure DataItem_Own_Loaded_UpdLock_Key()
    begin
        Cell := 'DataItem_Own_Loaded_UpdLock_Key';
        DataItemOwn('UpdLock', true);
    end;

    [Test]
    procedure DataItem_OtherInstance_Loaded_Key()
    begin
        Cell := 'DataItem_OtherInstance_Loaded_Key';
        DataItemOther('', true);
    end;

    [Test]
    procedure DataItem_OtherInstance_Loaded_UpdLock_Key()
    begin
        Cell := 'DataItem_OtherInstance_Loaded_UpdLock_Key';
        DataItemOther('UpdLock', true);
    end;

    [Test]
    procedure DataItem_Nested_Loaded_Key()
    begin
        Cell := 'DataItem_Nested_Loaded_Key';
        NestedItem('', true);
    end;

    [Test]
    procedure DataItem_Nested_Own_Plain_Key()
    begin
        Cell := 'DataItem_Nested_Own_Plain_Key';
        NestedOwn('', false);
    end;

    [Test]
    procedure DataItem_Nested_Own_Loaded_Key()
    begin
        Cell := 'DataItem_Nested_Own_Loaded_Key';
        NestedOwn('', true);
    end;

    [Test]
    procedure DataItem_Nested_Own_Loaded_UpdLock_Key()
    begin
        Cell := 'DataItem_Nested_Own_Loaded_UpdLock_Key';
        NestedOwn('UpdLock', true);
    end;

    local procedure DataItemOwn(Level: Text; Loaded: Boolean)
    var
        Log: Codeunit "BVR Log";
        CallerReport: Report "BVR Report";
    begin
        Seed();
        Log.Start('Key', Level, Loaded);
        Log.SetOwn();
        CallerReport.Run();
        Show(Log.Get());
    end;

    local procedure DataItemOther(Level: Text; Loaded: Boolean)
    var
        Log: Codeunit "BVR Log";
        CallerReport: Report "BVR Report";
    begin
        Seed();
        Log.Start('Key', Level, Loaded);
        Log.SetOther();
        CallerReport.Run();
        Show(Log.Get());
    end;

    local procedure NestedItem(Level: Text; Loaded: Boolean)
    var
        Log: Codeunit "BVR Log";
        CallerReport: Report "BVR Nested Report";
    begin
        Seed();
        Log.Start('Key', Level, Loaded);
        CallerReport.Run();
        Show(Log.Get());
    end;

    local procedure NestedOwn(Level: Text; Loaded: Boolean)
    var
        Log: Codeunit "BVR Log";
        CallerReport: Report "BVR Nested Report";
    begin
        Seed();
        Log.Start('Key', Level, Loaded);
        Log.SetOwn();
        CallerReport.Run();
        Show(Log.Get());
    end;

    [Test]
    procedure DataItem_Plain()
    begin
        Cell := 'DataItem_Plain';
        DataItem('CalcFields', '', false);
    end;

    [Test]
    procedure DataItem_UpdLock()
    begin
        Cell := 'DataItem_UpdLock';
        DataItem('CalcFields', 'UpdLock', false);
    end;

    [Test]
    procedure DataItem_Loaded_Key()
    begin
        Cell := 'DataItem_Loaded_Key';
        DataItem('Key', '', true);
    end;

    [Test]
    procedure DataItem_Loaded_UpdLock_Key()
    begin
        Cell := 'DataItem_Loaded_UpdLock_Key';
        DataItem('Key', 'UpdLock', true);
    end;

    local procedure AutoCalc(Level: Text; Loaded: Boolean)
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
        Callee: Codeunit "BVR Callee";
        Reading: Text;
    begin
        Seed();
        Row.SetAutoCalcFields(Total);
        if Loaded then
            Tools.LoadedLoop(Row, Level)
        else
            Tools.Prepare(Row, Level);
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'Key', Reading);
        Reading += ' | after ' + Tools.State(Row) + ' total=' + Format(Row.Total);
        Show(Reading);
    end;

    [Test]
    procedure AutoCalc_Default()
    begin
        Cell := 'AutoCalc_Default';
        AutoCalc('', false);
    end;

    [Test]
    procedure AutoCalc_UpdLock()
    begin
        Cell := 'AutoCalc_UpdLock';
        AutoCalc('UpdLock', false);
    end;

    [Test]
    procedure AutoCalc_Loaded()
    begin
        Cell := 'AutoCalc_Loaded';
        AutoCalc('', true);
    end;

    [Test]
    procedure AutoCalc_Loaded_UpdLock()
    begin
        Cell := 'AutoCalc_Loaded_UpdLock';
        AutoCalc('UpdLock', true);
    end;

    [Test]
    procedure UpdLockAfterRead()
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
        Callee: Codeunit "BVR Callee";
        Reading: Text;
    begin
        Cell := 'UpdLockAfterRead';
        Seed();
        Tools.Prepare(Row, '');
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Show(Reading);
    end;

    var
        Cell: Text;

    local procedure Count_Cell(Kind: Text; Count: Integer; Loaded: Boolean)
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
        Impl: Codeunit "BVR Impl";
        CalleePage: Page "BVR Page";
        CalleeReport: Report "BVR Report";
        Taker: Interface "BVR Taker";
        Reading: Text;
    begin
        Seed();
        if Loaded then
            Tools.LoadedCount(Row, Count, '')
        else
            Tools.PrepareCount(Row, Count, 'UpdLock');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        case Kind of
            'Interface':
                begin
                    Taker := Impl;
                    Taker.Take(Row, Tools.UseFor(Loaded), Reading);
                end;
            'Page':
                CalleePage.Take(Row, Tools.UseFor(Loaded), Reading);
            'Report':
                CalleeReport.Take(Row, Tools.UseFor(Loaded), Reading);
            'TableExt':
                Row.TakeInExt(Row, Tools.UseFor(Loaded), Reading);
        end;
        Reading += ' | after ' + Tools.State(Row);
        Show(Reading);
    end;

    [Test]
    procedure OneFilters_Interface_UpdLock()
    begin
        Cell := 'OneFilters_Interface_UpdLock';
        Count_Cell('Interface', 1, false);
    end;

    [Test]
    procedure OneFilters_Interface_Loaded()
    begin
        Cell := 'OneFilters_Interface_Loaded';
        Count_Cell('Interface', 1, true);
    end;

    [Test]
    procedure OneFilters_Page_UpdLock()
    begin
        Cell := 'OneFilters_Page_UpdLock';
        Count_Cell('Page', 1, false);
    end;

    [Test]
    procedure OneFilters_Page_Loaded()
    begin
        Cell := 'OneFilters_Page_Loaded';
        Count_Cell('Page', 1, true);
    end;

    [Test]
    procedure OneFilters_Report_UpdLock()
    begin
        Cell := 'OneFilters_Report_UpdLock';
        Count_Cell('Report', 1, false);
    end;

    [Test]
    procedure OneFilters_Report_Loaded()
    begin
        Cell := 'OneFilters_Report_Loaded';
        Count_Cell('Report', 1, true);
    end;

    [Test]
    procedure OneFilters_TableExt_UpdLock()
    begin
        Cell := 'OneFilters_TableExt_UpdLock';
        Count_Cell('TableExt', 1, false);
    end;

    [Test]
    procedure OneFilters_TableExt_Loaded()
    begin
        Cell := 'OneFilters_TableExt_Loaded';
        Count_Cell('TableExt', 1, true);
    end;

    [Test]
    procedure ThreeFilters_Interface_UpdLock()
    begin
        Cell := 'ThreeFilters_Interface_UpdLock';
        Count_Cell('Interface', 3, false);
    end;

    [Test]
    procedure ThreeFilters_Interface_Loaded()
    begin
        Cell := 'ThreeFilters_Interface_Loaded';
        Count_Cell('Interface', 3, true);
    end;

    [Test]
    procedure ThreeFilters_Page_UpdLock()
    begin
        Cell := 'ThreeFilters_Page_UpdLock';
        Count_Cell('Page', 3, false);
    end;

    [Test]
    procedure ThreeFilters_Page_Loaded()
    begin
        Cell := 'ThreeFilters_Page_Loaded';
        Count_Cell('Page', 3, true);
    end;

    [Test]
    procedure ThreeFilters_Report_UpdLock()
    begin
        Cell := 'ThreeFilters_Report_UpdLock';
        Count_Cell('Report', 3, false);
    end;

    [Test]
    procedure ThreeFilters_Report_Loaded()
    begin
        Cell := 'ThreeFilters_Report_Loaded';
        Count_Cell('Report', 3, true);
    end;

    [Test]
    procedure ThreeFilters_TableExt_UpdLock()
    begin
        Cell := 'ThreeFilters_TableExt_UpdLock';
        Count_Cell('TableExt', 3, false);
    end;

    [Test]
    procedure ThreeFilters_TableExt_Loaded()
    begin
        Cell := 'ThreeFilters_TableExt_Loaded';
        Count_Cell('TableExt', 3, true);
    end;

    [Test]
    procedure FiveFilters_Interface_UpdLock()
    begin
        Cell := 'FiveFilters_Interface_UpdLock';
        Count_Cell('Interface', 5, false);
    end;

    [Test]
    procedure FiveFilters_Interface_Loaded()
    begin
        Cell := 'FiveFilters_Interface_Loaded';
        Count_Cell('Interface', 5, true);
    end;

    [Test]
    procedure FiveFilters_Page_UpdLock()
    begin
        Cell := 'FiveFilters_Page_UpdLock';
        Count_Cell('Page', 5, false);
    end;

    [Test]
    procedure FiveFilters_Page_Loaded()
    begin
        Cell := 'FiveFilters_Page_Loaded';
        Count_Cell('Page', 5, true);
    end;

    [Test]
    procedure FiveFilters_Report_UpdLock()
    begin
        Cell := 'FiveFilters_Report_UpdLock';
        Count_Cell('Report', 5, false);
    end;

    [Test]
    procedure FiveFilters_Report_Loaded()
    begin
        Cell := 'FiveFilters_Report_Loaded';
        Count_Cell('Report', 5, true);
    end;

    [Test]
    procedure FiveFilters_TableExt_UpdLock()
    begin
        Cell := 'FiveFilters_TableExt_UpdLock';
        Count_Cell('TableExt', 5, false);
    end;

    [Test]
    procedure FiveFilters_TableExt_Loaded()
    begin
        Cell := 'FiveFilters_TableExt_Loaded';
        Count_Cell('TableExt', 5, true);
    end;

    // The facts that keep a page, report, table or table extension callee at main's answer.
    [Test]
    procedure Closed_FromTrigger()
    var
        Log: Codeunit "BVR Log";
    begin
        Cell := 'Closed_FromTrigger';
        Seed();
        Codeunit.Run(Codeunit::"BVR Trigger Caller");
        Show(Log.Get());
    end;

    [Test]
    procedure Closed_Attribute()
    begin
        Cell := 'Closed_Attribute';
        AttributedCall();
    end;

    [NonDebuggable]
    local procedure AttributedCall()
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
        CalleePage: Page "BVR Page";
        Reading: Text;
    begin
        Seed();
        Tools.Prepare(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        CalleePage.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Show(Reading);
    end;

    [Test]
    procedure Closed_XRec()
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
        Reading: Text;
    begin
        Cell := 'Closed_XRec';
        Seed();
        Tools.Prepare(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Row.XRecToOwn('CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
        Show(Reading);
    end;
}
