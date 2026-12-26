// MarkedOnly with other view parts, a view the handler sets, a Custom layout: the expected logs are what a BC of the 28 series, minor 5, wrote.
codeunit 95324 "RHV MarkedOnly Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    // Rows 1, 2, 3 with Qty 30, 10, 20; Other holds one row.
    local procedure Start(var Row: Record "RHV Row")
    var
        Other: Record "RHV Other";
        I: Integer;
        Discard: Text;
    begin
        Row.Reset();
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            case I of
                1: Row.Qty := 30;
                2: Row.Qty := 10;
                3: Row.Qty := 20;
            end;
            Row.Insert();
        end;
        Other.DeleteAll();
        Other.Id := 7;
        Other.Insert();
        // Report.Run and RunModal stop the transaction when the rows are still uncommitted.
        Commit();
        Row.Reset();
        Discard := Log.Take();
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_Window_Save_Descending()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.Ascending(false);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id false 2;row 3;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_Window_Save_Key()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.SetCurrentKey(Qty);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Qty true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_Window_Save_Group()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.FilterGroup(2);
        Row.SetRange(Id, 3);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes, Id: 3];predata Row [Marked: Yes, Id: 3] Id true 1;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_Window_Save_NoMarks()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 0;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_Window_Save_Temp()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        TempRow.Id := 2;
        TempRow.Insert();
        TempRow.Mark(true);
        TempRow.SetRange(Id, 2);
        TempRow.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, TempRow);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_Window_Save_OtherTable()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Other.FindFirst();
        Other.Mark(true);
        Other.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, Other);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_NoWindow_Save_Temp()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        TempRow.Id := 2;
        TempRow.Insert();
        TempRow.Mark(true);
        TempRow.SetRange(Id, 2);
        TempRow.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, TempRow);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_NoWindow_Save_OtherTable()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Other.FindFirst();
        Other.Mark(true);
        Other.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Other);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SetRowSavePage')]
    procedure Page_Window_SetRowSave_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ReadSavePage')]
    procedure Page_Window_ReadSave_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;view [] Id true;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('RefSavePage')]
    procedure Page_Window_RefSave_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Id: 1..2];predata Row [Id: 1..2] Id true 2;row 1;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ParamSavePage')]
    procedure Page_Window_ParamSave_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;rp.open;pre [Marked: Yes, Id: 1..2];predata Row [Marked: Yes, Id: 1..2] Id true 1;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ClearSavePage')]
    procedure Page_Window_ClearSave_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SetRowSavePage')]
    procedure Page_NoWindow_SetRowSave_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ReadSavePage')]
    procedure Page_NoWindow_ReadSave_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;view [] Id true;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ParamSavePage')]
    procedure Page_NoWindow_ParamSave_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;rp.open;pre [Marked: Yes, Id: 1..2];predata Row [Marked: Yes, Id: 1..2] Id true 1;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ClearSavePage')]
    procedure Page_NoWindow_ClearSave_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SetOtherSaveDataTwo')]
    procedure DataTwo_Window_SetOtherSave_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV DataTwo", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;predata Other [Id: 8] Id true 0;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('NothingPage')]
    procedure Page_NoWindow_Nothing_OtherTable()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Other.FindFirst();
        Other.Mark(true);
        Other.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Other);
        Assert.AreEqual('init;rp.init;H;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('NothingPage')]
    procedure Page_Window_Nothing_OtherTable()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Other.FindFirst();
        Other.Mark(true);
        Other.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, Other);
        Assert.AreEqual('init;rp.init;H;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SaveWord')]
    procedure Word_Window_Save_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Word", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SaveRdlc')]
    procedure Rdlc_Window_Save_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Rdlc", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SaveExcel')]
    procedure Excel_Window_Save_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Excel", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('NothingCustom')]
    procedure Custom_Run()
    var
        Row: Record "RHV Row";
        Rep: Report "RHV Custom";
        Parameters: Text;
    begin
        Start(Row);
        Report.Run(Report::"RHV Custom");
        Assert.AreEqual('init;rp.init;H;[]', Log.Take() + '[' + Parameters + ']', 'what ran');
    end;

    [Test]
    [HandlerFunctions('NothingCustom')]
    procedure Custom_RunModal()
    var
        Row: Record "RHV Row";
        Rep: Report "RHV Custom";
        Parameters: Text;
    begin
        Start(Row);
        Report.RunModal(Report::"RHV Custom");
        Assert.AreEqual('init;rp.init;H;[]', Log.Take() + '[' + Parameters + ']', 'what ran');
    end;

    [Test]
    [HandlerFunctions('NothingCustom')]
    procedure Custom_RunVariable()
    var
        Row: Record "RHV Row";
        Rep: Report "RHV Custom";
        Parameters: Text;
    begin
        Start(Row);
        Rep.Run();
        Assert.AreEqual('init;rp.init;H;[]', Log.Take() + '[' + Parameters + ']', 'what ran');
    end;

    [Test]
    [HandlerFunctions('NothingCustom')]
    procedure Custom_RunRequestPage()
    var
        Row: Record "RHV Row";
        Rep: Report "RHV Custom";
        Parameters: Text;
    begin
        Start(Row);
        Parameters := Report.RunRequestPage(Report::"RHV Custom");
        Assert.AreEqual('init;rp.init;H;[]', Log.Take() + '[' + Parameters + ']', 'what ran');
    end;

    [Test]
    [HandlerFunctions('NothingCustom')]
    procedure Custom_RunRequestPageVariable()
    var
        Row: Record "RHV Row";
        Rep: Report "RHV Custom";
        Parameters: Text;
    begin
        Start(Row);
        Parameters := Rep.RunRequestPage();
        Assert.AreEqual('init;rp.init;H;[]', Log.Take() + '[' + Parameters + ']', 'what ran');
    end;

    [ReportHandler]
    procedure NothingCustom(var Rep: Report "RHV Custom")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');

    end;

    [ReportHandler]
    procedure SetOtherSaveDataTwo(var Rep: Report "RHV DataTwo")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Other.SetRange(Id, 8);
        Rep.SetTableView(Other);
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure SaveExcel(var Rep: Report "RHV Excel")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure ClearSavePage(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Clear(Rep);
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure NothingPage(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');

    end;

    [ReportHandler]
    procedure ParamSavePage(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHV Page" id="95310"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1) WHERE(Field1=1(1..2))</DataItem></DataItems></ReportParameters>', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure ReadSavePage(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Log.Add('view ' + Rep.ViewNow());
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure RefSavePage(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Row.SetRange(Id, 1, 2);
        Ref.GetTable(Row);
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr, Ref);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure SavePage(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure SetRowSavePage(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Row.SetRange(Id, 1, 2);
        Rep.SetTableView(Row);
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure SaveRdlc(var Rep: Report "RHV Rdlc")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure SaveWord(var Rep: Report "RHV Word")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;
}

// Main and head pass these: no test of this codeunit is refused on main.
codeunit 95333 "RHV Kept MarkedOnly Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    // Rows 1, 2, 3 with Qty 30, 10, 20; Other holds one row.
    local procedure Start(var Row: Record "RHV Row")
    var
        Other: Record "RHV Other";
        I: Integer;
        Discard: Text;
    begin
        Row.Reset();
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            case I of
                1: Row.Qty := 30;
                2: Row.Qty := 10;
                3: Row.Qty := 20;
            end;
            Row.Insert();
        end;
        Other.DeleteAll();
        Other.Id := 7;
        Other.Insert();
        // Report.Run and RunModal stop the transaction when the rows are still uncommitted.
        Commit();
        Row.Reset();
        Discard := Log.Take();
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_NoWindow_Save_Descending()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.Ascending(false);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id false 2;row 3;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_NoWindow_Save_Key()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.SetCurrentKey(Qty);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Qty true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_NoWindow_Save_Group()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.FilterGroup(2);
        Row.SetRange(Id, 3);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes, Id: 3];predata Row [Marked: Yes, Id: 3] Id true 1;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_NoWindow_Save_NoMarks()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 0;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('RefSavePage')]
    procedure Page_NoWindow_RefSave_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Id: 1..2];predata Row [Id: 1..2] Id true 2;row 1;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SetOtherSaveDataTwo')]
    procedure DataTwo_NoWindow_SetOtherSave_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV DataTwo", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;predata Other [Id: 8] Id true 0;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SaveTwicePage')]
    procedure Page_NoWindow_SaveTwice_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SaveWord')]
    procedure Word_NoWindow_Save_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Word", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SaveRdlc')]
    procedure Rdlc_NoWindow_Save_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Rdlc", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SaveExcel')]
    procedure Excel_NoWindow_Save_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Excel", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('NothingCustom')]
    procedure Custom_RunNoWindow()
    var
        Row: Record "RHV Row";
        Rep: Report "RHV Custom";
        Parameters: Text;
    begin
        Start(Row);
        Report.Run(Report::"RHV Custom", false);
        Assert.AreEqual('init;rp.init;H;[]', Log.Take() + '[' + Parameters + ']', 'what ran');
    end;

    [ReportHandler]
    procedure NothingCustom(var Rep: Report "RHV Custom")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');

    end;

    [ReportHandler]
    procedure SetOtherSaveDataTwo(var Rep: Report "RHV DataTwo")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Other.SetRange(Id, 8);
        Rep.SetTableView(Other);
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure SaveExcel(var Rep: Report "RHV Excel")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure RefSavePage(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Row.SetRange(Id, 1, 2);
        Ref.GetTable(Row);
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr, Ref);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure SavePage(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure SaveTwicePage(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
        if Rep.SaveAs('', ReportFormat::Xml, OutStr) then
            Log.Add('saved twice')
        else
            Log.Add(GetLastErrorText());
    end;

    [ReportHandler]
    procedure SaveRdlc(var Rep: Report "RHV Rdlc")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure SaveWord(var Rep: Report "RHV Word")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;
}

// Refused on main and on head: a codeunit of its own, so that no other test runs after it.
codeunit 95334 "RHV Refused Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    // Rows 1, 2, 3 with Qty 30, 10, 20; Other holds one row.
    local procedure Start(var Row: Record "RHV Row")
    var
        Other: Record "RHV Other";
        I: Integer;
        Discard: Text;
    begin
        Row.Reset();
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            case I of
                1: Row.Qty := 30;
                2: Row.Qty := 10;
                3: Row.Qty := 20;
            end;
            Row.Insert();
        end;
        Other.DeleteAll();
        Other.Id := 7;
        Other.Insert();
        // Report.Run and RunModal stop the transaction when the rows are still uncommitted.
        Commit();
        Row.Reset();
        Discard := Log.Take();
    end;

    [Test]
    [HandlerFunctions('RunSavePage')]
    procedure Page_NoWindow_RunSave_Plain()
    var
        Row: Record "RHV Row";
        TempRow: Record "RHV Row" temporary;
        Other: Record "RHV Other";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        asserterror Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('The object has been run. Use the function CLEAR(Report).', GetLastErrorText(), 'error');
    end;

    [ReportHandler]
    procedure RunSavePage(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        Ref: RecordRef;
        OutStr: OutStream;
    begin
        Log.Add('H');
        asserterror Rep.Execute('');
        Log.Add('E ' + GetLastErrorText());
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;
}
