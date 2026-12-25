// Review round 3: a SaveAs in a procedure the [ReportHandler] calls, over reports whose OnInitReport or OnInit reads the data
// item. Every expected text is the log BC 28.5 wrote for that cell.
codeunit 95341 "RHV Early Read Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    [Test]
    [HandlerFunctions('NoneHelper')]
    procedure None_Helper_NoWindow_S()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('S');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV None", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('NoneHelper')]
    procedure None_Helper_NoWindow_VS()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('VS');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV None", false, false, Row);
        Assert.AreEqual('init;rp.init;H;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('NoneHelper')]
    procedure None_Helper_NoWindow_CS()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('CS');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV None", false, false, Row);
        Assert.AreEqual('init;rp.init;H;clear;init;rp.init;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InitHelper')]
    procedure Init_Helper_NoWindow_S()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('S');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Init", false, false, Row);
        Assert.AreEqual('init [];rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InitHelper')]
    procedure Init_Helper_NoWindow_VS()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('VS');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Init", false, false, Row);
        Assert.AreEqual('init [];rp.init;H;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InitHelper')]
    procedure Init_Helper_NoWindow_CS()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('CS');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Init", false, false, Row);
        Assert.AreEqual('init [];rp.init;H;clear;init [];rp.init;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InitIdHere')]
    procedure InitId_Here_Window_S()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('S');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV InitId", true, false, Row);
        Assert.AreEqual('init 0;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InitIdHere')]
    procedure InitId_Here_Window_CVS()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('CVS');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV InitId", true, false, Row);
        Assert.AreEqual('init 0;rp.init;H;clear;init 0;rp.init;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InitIdHelper')]
    procedure InitId_Helper_NoWindow_S()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('S');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV InitId", false, false, Row);
        Assert.AreEqual('init 0;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InitIdHelper')]
    procedure InitId_Helper_NoWindow_VS()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('VS');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV InitId", false, false, Row);
        Assert.AreEqual('init 0;rp.init;H;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InitIdHelper')]
    procedure InitId_Helper_NoWindow_CS()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('CS');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV InitId", false, false, Row);
        Assert.AreEqual('init 0;rp.init;H;clear;init 0;rp.init;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageIdHere')]
    procedure PageId_Here_Window_S()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('S');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV PageId", true, false, Row);
        Assert.AreEqual('init;rp.init 0;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageIdHere')]
    procedure PageId_Here_Window_CVS()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('CVS');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV PageId", true, false, Row);
        Assert.AreEqual('init;rp.init 0;H;clear;init;rp.init 0;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageIdHelper')]
    procedure PageId_Helper_NoWindow_S()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('S');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV PageId", false, false, Row);
        Assert.AreEqual('init;rp.init 0;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageIdHelper')]
    procedure PageId_Helper_NoWindow_VS()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('VS');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV PageId", false, false, Row);
        Assert.AreEqual('init;rp.init 0;H;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageIdHelper')]
    procedure PageId_Helper_NoWindow_CS()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('CS');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV PageId", false, false, Row);
        Assert.AreEqual('init;rp.init 0;H;clear;init;rp.init 0;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InitOtherHelper')]
    procedure InitOther_Helper_NoWindow_S()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('S');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV InitOther", false, false, Row);
        Assert.AreEqual('init 3;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InitOtherHelper')]
    procedure InitOther_Helper_NoWindow_VS()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('VS');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV InitOther", false, false, Row);
        Assert.AreEqual('init 3;rp.init;H;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InitOtherHelper')]
    procedure InitOther_Helper_NoWindow_CS()
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan('CS');
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV InitOther", false, false, Row);
        Assert.AreEqual('init 3;rp.init;H;clear;init 3;rp.init;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure NoneHelper(var Rep: Report "RHV None")
    begin
        DoNone(Rep);
    end;

    local procedure DoNone(var Rep: Report "RHV None")
    var
        Row: Record "RHV Row";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
        Plan: Text;
        I: Integer;
    begin
        Log.Add('H');
        Plan := Log.GetPlan();
        Row.SetRange(Id, 1);
        Target.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Plan) do
            case Plan[I] of
                'S':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'C':
                    begin
                        Clear(Rep);
                        Log.Add('clear');
                    end;
                'V':
                    begin
                        Rep.SetTableView(Row);
                        Log.Add('view');
                    end;
            end;
    end;

    [ReportHandler]
    procedure InitHelper(var Rep: Report "RHV Init")
    begin
        DoInit(Rep);
    end;

    local procedure DoInit(var Rep: Report "RHV Init")
    var
        Row: Record "RHV Row";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
        Plan: Text;
        I: Integer;
    begin
        Log.Add('H');
        Plan := Log.GetPlan();
        Row.SetRange(Id, 1);
        Target.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Plan) do
            case Plan[I] of
                'S':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'C':
                    begin
                        Clear(Rep);
                        Log.Add('clear');
                    end;
                'V':
                    begin
                        Rep.SetTableView(Row);
                        Log.Add('view');
                    end;
            end;
    end;

    [ReportHandler]
    procedure InitIdHere(var Rep: Report "RHV InitId")
    var
        Row: Record "RHV Row";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
        Plan: Text;
        I: Integer;
    begin
        Log.Add('H');
        Plan := Log.GetPlan();
        Row.SetRange(Id, 1);
        Target.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Plan) do
            case Plan[I] of
                'S':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'C':
                    begin
                        Clear(Rep);
                        Log.Add('clear');
                    end;
                'V':
                    begin
                        Rep.SetTableView(Row);
                        Log.Add('view');
                    end;
            end;
    end;

    [ReportHandler]
    procedure InitIdHelper(var Rep: Report "RHV InitId")
    begin
        DoInitId(Rep);
    end;

    local procedure DoInitId(var Rep: Report "RHV InitId")
    var
        Row: Record "RHV Row";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
        Plan: Text;
        I: Integer;
    begin
        Log.Add('H');
        Plan := Log.GetPlan();
        Row.SetRange(Id, 1);
        Target.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Plan) do
            case Plan[I] of
                'S':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'C':
                    begin
                        Clear(Rep);
                        Log.Add('clear');
                    end;
                'V':
                    begin
                        Rep.SetTableView(Row);
                        Log.Add('view');
                    end;
            end;
    end;

    [ReportHandler]
    procedure PageIdHere(var Rep: Report "RHV PageId")
    var
        Row: Record "RHV Row";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
        Plan: Text;
        I: Integer;
    begin
        Log.Add('H');
        Plan := Log.GetPlan();
        Row.SetRange(Id, 1);
        Target.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Plan) do
            case Plan[I] of
                'S':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'C':
                    begin
                        Clear(Rep);
                        Log.Add('clear');
                    end;
                'V':
                    begin
                        Rep.SetTableView(Row);
                        Log.Add('view');
                    end;
            end;
    end;

    [ReportHandler]
    procedure PageIdHelper(var Rep: Report "RHV PageId")
    begin
        DoPageId(Rep);
    end;

    local procedure DoPageId(var Rep: Report "RHV PageId")
    var
        Row: Record "RHV Row";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
        Plan: Text;
        I: Integer;
    begin
        Log.Add('H');
        Plan := Log.GetPlan();
        Row.SetRange(Id, 1);
        Target.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Plan) do
            case Plan[I] of
                'S':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'C':
                    begin
                        Clear(Rep);
                        Log.Add('clear');
                    end;
                'V':
                    begin
                        Rep.SetTableView(Row);
                        Log.Add('view');
                    end;
            end;
    end;

    [ReportHandler]
    procedure InitOtherHelper(var Rep: Report "RHV InitOther")
    begin
        DoInitOther(Rep);
    end;

    local procedure DoInitOther(var Rep: Report "RHV InitOther")
    var
        Row: Record "RHV Row";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
        Plan: Text;
        I: Integer;
    begin
        Log.Add('H');
        Plan := Log.GetPlan();
        Row.SetRange(Id, 1);
        Target.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Plan) do
            case Plan[I] of
                'S':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'C':
                    begin
                        Clear(Rep);
                        Log.Add('clear');
                    end;
                'V':
                    begin
                        Rep.SetTableView(Row);
                        Log.Add('view');
                    end;
            end;
    end;

    local procedure Start()
    var
        Row: Record "RHV Row";
        I: Integer;
        Discard: Text;
    begin
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Qty := 40 - 10 * I;
            Row.Insert();
        end;
        Commit();
        Discard := Log.Take();
    end;
}
