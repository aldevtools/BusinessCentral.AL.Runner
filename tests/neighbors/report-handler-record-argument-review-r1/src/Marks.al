// A record argument with marks or MarkedOnly: the expected logs are what a BC of the 28 series, minor 5, wrote.
codeunit 95323 "RHV Marks Tests"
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
    [HandlerFunctions('ReadPage')]
    procedure Page_Run_Window_Read_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;view [] Id true;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_Run_Window_Save_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 1;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ReadPage')]
    procedure Page_Run_NoWindow_Read_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;view [] Id true;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ReadProcPage')]
    procedure ProcPage_Run_Window_Read_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;view [] Id true;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('RunProcPage')]
    procedure ProcPage_Run_Window_Run_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ExecuteProcPage')]
    procedure ProcPage_Run_Window_Execute_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ReadPage')]
    procedure Page_RunModal_Window_Read_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.RunModal(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;view [] Id true;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_RunModal_Window_Save_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.RunModal(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 1;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ReadPage')]
    procedure Page_RunModal_NoWindow_Read_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.RunModal(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;view [] Id true;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ReadProcPage')]
    procedure ProcPage_RunModal_Window_Read_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;view [] Id true;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('RunProcPage')]
    procedure ProcPage_RunModal_Window_Run_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ExecuteProcPage')]
    procedure ProcPage_RunModal_Window_Execute_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_RunModal_Window_Save_Marked()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Report.RunModal(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_RunModal_Window_Save_MarkedAndFilter()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(1);
        Row.Mark(true);
        Row.SetRange(Id, 2, 3);
        Row.MarkedOnly(true);
        Report.RunModal(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes, Id: 2..3];predata Row [Marked: Yes, Id: 2..3] Id true 1;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('RunProcPage')]
    procedure ProcPage_Run_Window_Run_MarkedAndFilter()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(1);
        Row.Mark(true);
        Row.SetRange(Id, 2, 3);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SaveNoPage')]
    procedure NoPage_RunModal_Window_Save_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.RunModal(Report::"RHV NoPage", true, false, Row);
        Assert.AreEqual('init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 1;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure SaveNoPage(var Rep: Report "RHV NoPage")
    var
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure ReadPage(var Rep: Report "RHV Page")
    begin
        Log.Add('H');
        Log.Add('view ' + Rep.ViewNow());
    end;

    [ReportHandler]
    procedure SavePage(var Rep: Report "RHV Page")
    var
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure ExecuteProcPage(var Rep: Report "RHV ProcPage")
    begin
        Log.Add('H');
        Rep.Execute('');
        Log.Add('ran');
    end;

    [ReportHandler]
    procedure ReadProcPage(var Rep: Report "RHV ProcPage")
    begin
        Log.Add('H');
        Log.Add('view ' + Rep.ViewNow());
    end;

    [ReportHandler]
    procedure RunProcPage(var Rep: Report "RHV ProcPage")
    begin
        Log.Add('H');
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran');
    end;
}

// Main and head pass these: no test of this codeunit is refused on main.
codeunit 95332 "RHV Kept Marks Tests"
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
    procedure Page_Run_NoWindow_Save_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 1;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SaveProcPage')]
    procedure ProcPage_Run_Window_Save_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        asserterror Report.Run(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('Report 95312 is a processing-only report. Output cannot be rendered and saved to a file.', GetLastErrorText(), 'error');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_RunModal_NoWindow_Save_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.RunModal(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 1;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SaveProcPage')]
    procedure ProcPage_RunModal_Window_Save_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        asserterror Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('Report 95312 is a processing-only report. Output cannot be rendered and saved to a file.', GetLastErrorText(), 'error');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_Run_NoWindow_Save_Marked()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('RunProcPage')]
    procedure ProcPage_Run_Window_Run_Marked()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Report.Run(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SavePage')]
    procedure Page_Run_NoWindow_Save_MarkedAndFilter()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(1);
        Row.Mark(true);
        Row.SetRange(Id, 2, 3);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes, Id: 2..3];predata Row [Marked: Yes, Id: 2..3] Id true 1;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('SaveNoPage')]
    procedure NoPage_RunModal_NoWindow_Save_MarkedOnly()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.RunModal(Report::"RHV NoPage", false, false, Row);
        Assert.AreEqual('init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 1;row 2;post;saved;', Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure SaveNoPage(var Rep: Report "RHV NoPage")
    var
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure SavePage(var Rep: Report "RHV Page")
    var
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure RunProcPage(var Rep: Report "RHV ProcPage")
    begin
        Log.Add('H');
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran');
    end;

    [ReportHandler]
    procedure SaveProcPage(var Rep: Report "RHV ProcPage")
    var
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;
}
