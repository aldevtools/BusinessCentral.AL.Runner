// Execute, Print and RunModal in a [ReportHandler] call the handler again, and a SaveAs after them reads no record.
// Every expected text is the log BC 28.5 wrote for that cell; the letters of a plan are the arms of StepsHandler.

codeunit 95294 "RHX Execute Print Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHX Assert";
        Log: Codeunit "RHX Log";

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Xu()
    begin
        RunSteps('X', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Wu()
    begin
        RunSteps('W', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_CuXu()
    begin
        RunSteps('CX', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_VuXu()
    begin
        RunSteps('VX', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;view;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_XuSu()
    begin
        RunSteps('XS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_WuSu()
    begin
        RunSteps('WS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;print;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_SuXu()
    begin
        RunSteps('SX', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_SuWu()
    begin
        RunSteps('SW', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Xu()
    begin
        RunSteps('X', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Wu()
    begin
        RunSteps('W', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_CuXu()
    begin
        RunSteps('CX', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_VuXu()
    begin
        RunSteps('VX', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;view;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_XuSu()
    begin
        RunSteps('XS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_WuSu()
    begin
        RunSteps('WS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;print;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_SuXu()
    begin
        RunSteps('SX', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_SuWu()
    begin
        RunSteps('SW', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;H2;print;end;', Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure StepsHandler(var Rep: Report "RHX Page")
    var
        Row: Record "RHX Row";
        Item: Record "RHX Item";
        Target: Record "RHX Target" temporary;
        Trig: Record "RHX Trigger";
        Mine: Report "RHX Page";
        SameRep: Report "RHX Same";
        DiffRep: Report "RHX Diff";
        Pub: Codeunit "RHX Pub";
        OutStr: OutStream;
        Plan: Text;
        Step: Text[1];
        I: Integer;
    begin
        if Log.NextCall() > 1 then begin
            Log.Add('H2');
            InnerSteps(Rep);
            exit;
        end;
        Log.Add('H');
        Plan := Log.GetPlan();
        Row.SetRange(Id, 1);
        Item.SetRange(Id, 12);
        Target.Data.CreateOutStream(OutStr);
        I := 1;
        while I <= StrLen(Plan) do begin
            Step := CopyStr(Plan, I, 1);
            if Step = '.' then begin
                I += 1;
                Act(Rep, CopyStr(Plan, I, 1));
            end else
                case Step of
                'X':
                    begin
                        Rep.Execute('');
                        Log.Add('exec');
                    end;
                'Y':
                    begin
                        Rep.Execute('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
                        Log.Add('execP');
                    end;
                'Z':
                    begin
                        Report.Execute(Report::"RHX Page", '');
                        Log.Add('exec4');
                    end;
                'W':
                    begin
                        Rep.Print('');
                        Log.Add('print');
                    end;
                'Q':
                    begin
                        Rep.Print('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
                        Log.Add('printP');
                    end;
                'R':
                    begin
                        Report.Print(Report::"RHX Page", '');
                        Log.Add('print4');
                    end;
                'U':
                    begin
                        Rep.RunModal();
                        Log.Add('ran');
                    end;
                'M':
                    begin
                        Mine.Execute('');
                        Log.Add('exec2');
                    end;
                'N':
                    begin
                        Mine.Print('');
                        Log.Add('print2');
                    end;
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
            I += 1;
        end;
    end;

    local procedure Act(var Rep: Report "RHX Page"; Step: Text[1])
    var
        Row: Record "RHX Row";
        Item: Record "RHX Item";
        Target: Record "RHX Target" temporary;
        Trig: Record "RHX Trigger";
        Mine: Report "RHX Page";
        SameRep: Report "RHX Same";
        DiffRep: Report "RHX Diff";
        Pub: Codeunit "RHX Pub";
        OutStr: OutStream;
    begin
        Row.SetRange(Id, 1);
        Item.SetRange(Id, 12);
        Target.Data.CreateOutStream(OutStr);
        case Step of
                'X':
                    begin
                        Rep.Execute('');
                        Log.Add('exec');
                    end;
                'Y':
                    begin
                        Rep.Execute('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
                        Log.Add('execP');
                    end;
                'Z':
                    begin
                        Report.Execute(Report::"RHX Page", '');
                        Log.Add('exec4');
                    end;
                'W':
                    begin
                        Rep.Print('');
                        Log.Add('print');
                    end;
                'Q':
                    begin
                        Rep.Print('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
                        Log.Add('printP');
                    end;
                'R':
                    begin
                        Report.Print(Report::"RHX Page", '');
                        Log.Add('print4');
                    end;
                'U':
                    begin
                        Rep.RunModal();
                        Log.Add('ran');
                    end;
                'M':
                    begin
                        Mine.Execute('');
                        Log.Add('exec2');
                    end;
                'N':
                    begin
                        Mine.Print('');
                        Log.Add('print2');
                    end;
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

    local procedure InnerSteps(var Rep: Report "RHX Page")
    var
        Target: Record "RHX Target" temporary;
        Mine: Report "RHX Page";
        OutStr: OutStream;
    begin
        Target.Data.CreateOutStream(OutStr);
        case Log.GetInner() of
            'S':
                begin
                    Rep.SaveAs('', ReportFormat::Xml, OutStr);
                    Log.Add('saved.in');
                end;
            'O':
                begin
                    Report.SaveAs(Report::"RHX Page", '', ReportFormat::Xml, OutStr);
                    Log.Add('saved.in4');
                end;
            'P':
                begin
                    Mine.SaveAs('', ReportFormat::Xml, OutStr);
                    Log.Add('saved.in2');
                end;
        end;
    end;

    local procedure Start()
    var
        Row: Record "RHX Row";
        Item: Record "RHX Item";
        Trig: Record "RHX Trigger";
        I: Integer;
        Discard: Text;
    begin
        Row.DeleteAll();
        Item.DeleteAll();
        Trig.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Qty := 40 - 10 * I;
            Row.Insert();
            Item.Id := 10 + I;
            Item.Insert();
        end;
        Commit();
        Discard := Log.Take();
    end;

    local procedure RunSteps(Plan: Text; Inner: Text; InitDoes: Text; ReqWindow: Boolean; Marked: Boolean)
    var
        Row: Record "RHX Row";
    begin
        Start();
        Log.Set(Plan, Inner, InitDoes);
        asserterror
        begin
            if Marked then begin
                Row.Get(2);
                Row.Mark(true);
                Row.Get(3);
                Row.Mark(true);
                Row.MarkedOnly(true);
                Report.Run(Report::"RHX Page", ReqWindow, false, Row);
            end else
                Report.Run(Report::"RHX Page", ReqWindow);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
    end;
}

codeunit 95297 "RHX Handed On Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHX Assert";
        Log: Codeunit "RHX Log";

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Xu_inS()
    begin
        RunSteps('X', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Wu_inS()
    begin
        RunSteps('W', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Uu_inS()
    begin
        RunSteps('U', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;ran;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Xu_inS()
    begin
        RunSteps('X', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Wu_inS()
    begin
        RunSteps('W', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Uu_inS()
    begin
        RunSteps('U', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;ran;end;', Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure StepsHandler(var Rep: Report "RHX Page")
    var
        Row: Record "RHX Row";
        Item: Record "RHX Item";
        Target: Record "RHX Target" temporary;
        Trig: Record "RHX Trigger";
        Mine: Report "RHX Page";
        SameRep: Report "RHX Same";
        DiffRep: Report "RHX Diff";
        Pub: Codeunit "RHX Pub";
        OutStr: OutStream;
        Plan: Text;
        Step: Text[1];
        I: Integer;
    begin
        if Log.NextCall() > 1 then begin
            Log.Add('H2');
            InnerSteps(Rep);
            exit;
        end;
        Log.Add('H');
        Plan := Log.GetPlan();
        Row.SetRange(Id, 1);
        Item.SetRange(Id, 12);
        Target.Data.CreateOutStream(OutStr);
        I := 1;
        while I <= StrLen(Plan) do begin
            Step := CopyStr(Plan, I, 1);
            if Step = '.' then begin
                I += 1;
                Act(Rep, CopyStr(Plan, I, 1));
            end else
                case Step of
                'X':
                    begin
                        Rep.Execute('');
                        Log.Add('exec');
                    end;
                'Y':
                    begin
                        Rep.Execute('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
                        Log.Add('execP');
                    end;
                'Z':
                    begin
                        Report.Execute(Report::"RHX Page", '');
                        Log.Add('exec4');
                    end;
                'W':
                    begin
                        Rep.Print('');
                        Log.Add('print');
                    end;
                'Q':
                    begin
                        Rep.Print('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
                        Log.Add('printP');
                    end;
                'R':
                    begin
                        Report.Print(Report::"RHX Page", '');
                        Log.Add('print4');
                    end;
                'U':
                    begin
                        Rep.RunModal();
                        Log.Add('ran');
                    end;
                'M':
                    begin
                        Mine.Execute('');
                        Log.Add('exec2');
                    end;
                'N':
                    begin
                        Mine.Print('');
                        Log.Add('print2');
                    end;
                'S':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
        end;
            I += 1;
        end;
    end;

    local procedure Act(var Rep: Report "RHX Page"; Step: Text[1])
    var
        Row: Record "RHX Row";
        Item: Record "RHX Item";
        Target: Record "RHX Target" temporary;
        Trig: Record "RHX Trigger";
        Mine: Report "RHX Page";
        SameRep: Report "RHX Same";
        DiffRep: Report "RHX Diff";
        Pub: Codeunit "RHX Pub";
        OutStr: OutStream;
    begin
        Row.SetRange(Id, 1);
        Item.SetRange(Id, 12);
        Target.Data.CreateOutStream(OutStr);
        case Step of
                'X':
                    begin
                        Rep.Execute('');
                        Log.Add('exec');
                    end;
                'Y':
                    begin
                        Rep.Execute('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
                        Log.Add('execP');
                    end;
                'Z':
                    begin
                        Report.Execute(Report::"RHX Page", '');
                        Log.Add('exec4');
                    end;
                'W':
                    begin
                        Rep.Print('');
                        Log.Add('print');
                    end;
                'Q':
                    begin
                        Rep.Print('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
                        Log.Add('printP');
                    end;
                'R':
                    begin
                        Report.Print(Report::"RHX Page", '');
                        Log.Add('print4');
                    end;
                'U':
                    begin
                        Rep.RunModal();
                        Log.Add('ran');
                    end;
                'M':
                    begin
                        Mine.Execute('');
                        Log.Add('exec2');
                    end;
                'N':
                    begin
                        Mine.Print('');
                        Log.Add('print2');
                    end;
                'S':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
        end;
    end;

    local procedure InnerSteps(var Rep: Report "RHX Page")
    var
        Target: Record "RHX Target" temporary;
        Mine: Report "RHX Page";
        OutStr: OutStream;
    begin
        Target.Data.CreateOutStream(OutStr);
        case Log.GetInner() of
            'S':
                begin
                    Rep.SaveAs('', ReportFormat::Xml, OutStr);
                    Log.Add('saved.in');
                end;
            'O':
                begin
                    Report.SaveAs(Report::"RHX Page", '', ReportFormat::Xml, OutStr);
                    Log.Add('saved.in4');
                end;
            'P':
                begin
                    Mine.SaveAs('', ReportFormat::Xml, OutStr);
                    Log.Add('saved.in2');
                end;
        end;
    end;

    local procedure Start()
    var
        Row: Record "RHX Row";
        Item: Record "RHX Item";
        Trig: Record "RHX Trigger";
        I: Integer;
        Discard: Text;
    begin
        Row.DeleteAll();
        Item.DeleteAll();
        Trig.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Qty := 40 - 10 * I;
            Row.Insert();
            Item.Id := 10 + I;
            Item.Insert();
        end;
        Commit();
        Discard := Log.Take();
    end;

    local procedure RunSteps(Plan: Text; Inner: Text; InitDoes: Text; ReqWindow: Boolean; Marked: Boolean)
    var
        Row: Record "RHX Row";
    begin
        Start();
        Log.Set(Plan, Inner, InitDoes);
        asserterror
        begin
            if Marked then begin
                Row.Get(2);
                Row.Mark(true);
                Row.Get(3);
                Row.Mark(true);
                Row.MarkedOnly(true);
                Report.Run(Report::"RHX Page", ReqWindow, false, Row);
            end else
                Report.Run(Report::"RHX Page", ReqWindow);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
    end;
}

codeunit 95298 "RHX More Execute Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHX Assert";
        Log: Codeunit "RHX Log";

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_XuXu()
    begin
        RunSteps('XX', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_WuWu()
    begin
        RunSteps('WW', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;print;H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_XuWu()
    begin
        RunSteps('XW', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_XuXuSu()
    begin
        RunSteps('XXS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_YuSu()
    begin
        RunSteps('YS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;execP;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_QuSu()
    begin
        RunSteps('QS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;printP;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_CuXuSu()
    begin
        RunSteps('CXS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];H2;exec;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_CuWuSu()
    begin
        RunSteps('CWS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];H2;print;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Mu2()
    begin
        RunSteps('M2', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec2;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Nu2()
    begin
        RunSteps('N2', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;print2;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_MuMu()
    begin
        RunSteps('MM', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec2;H2;exec2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Mu2Su()
    begin
        RunSteps('M2S', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec2;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved2;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_XuxSu()
    begin
        RunSteps('X.S', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_xXuxSu()
    begin
        RunSteps('.X.S', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_SuXuSu()
    begin
        RunSteps('SXS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;H2;exec;The object has been run. Use the function CLEAR(Report).;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_SuYu()
    begin
        RunSteps('SY', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;H2;execP;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_SuQu()
    begin
        RunSteps('SQ', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;H2;printP;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_UuXu()
    begin
        RunSteps('UX', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;ran;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_XuUu()
    begin
        RunSteps('XU', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;ran;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_UuSu()
    begin
        RunSteps('US', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;ran;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Xu2()
    begin
        RunSteps('X2', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Xu4()
    begin
        RunSteps('X4', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved4;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Wu2()
    begin
        RunSteps('W2', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;print;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Wu4()
    begin
        RunSteps('W4', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;print;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved4;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_VuXuSu()
    begin
        RunSteps('VXS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;view;H2;exec;pre [Id: 1];predata [Id: 1] 1;row 1;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_XuVuSu()
    begin
        RunSteps('XVS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;view;pre [Id: 1];predata [Id: 1] 1;row 1;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_XuCuSu()
    begin
        RunSteps('XCS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;clear;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_XuCuxSu()
    begin
        RunSteps('XC.S', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;clear;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_ZuSu()
    begin
        RunSteps('ZS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec4;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_RuSu()
    begin
        RunSteps('RS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;print4;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_XuUuSu()
    begin
        RunSteps('XUS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;ran;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_XuSuSu()
    begin
        RunSteps('XSS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_XuSuXu()
    begin
        RunSteps('XSX', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_XuXu()
    begin
        RunSteps('XX', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_WuWu()
    begin
        RunSteps('WW', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;print;H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_XuWu()
    begin
        RunSteps('XW', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_XuXuSu()
    begin
        RunSteps('XXS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_YuSu()
    begin
        RunSteps('YS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;execP;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_QuSu()
    begin
        RunSteps('QS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;printP;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_CuXuSu()
    begin
        RunSteps('CXS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];H2;exec;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_CuWuSu()
    begin
        RunSteps('CWS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];H2;print;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Mu2()
    begin
        RunSteps('M2', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec2;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Nu2()
    begin
        RunSteps('N2', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;print2;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_MuMu()
    begin
        RunSteps('MM', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec2;H2;exec2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Mu2Su()
    begin
        RunSteps('M2S', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec2;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved2;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_XuxSu()
    begin
        RunSteps('X.S', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_xXuxSu()
    begin
        RunSteps('.X.S', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_SuXuSu()
    begin
        RunSteps('SXS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;H2;exec;The object has been run. Use the function CLEAR(Report).;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_SuYu()
    begin
        RunSteps('SY', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;H2;execP;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_SuQu()
    begin
        RunSteps('SQ', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;H2;printP;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_UuXu()
    begin
        RunSteps('UX', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;ran;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_XuUu()
    begin
        RunSteps('XU', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;ran;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_UuSu()
    begin
        RunSteps('US', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;ran;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Xu2()
    begin
        RunSteps('X2', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Xu4()
    begin
        RunSteps('X4', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved4;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Wu2()
    begin
        RunSteps('W2', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;print;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Wu4()
    begin
        RunSteps('W4', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;print;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved4;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_VuXuSu()
    begin
        RunSteps('VXS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;view;H2;exec;pre [Id: 1];predata [Id: 1] 1;row 1;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_XuVuSu()
    begin
        RunSteps('XVS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;view;pre [Id: 1];predata [Id: 1] 1;row 1;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_XuCuSu()
    begin
        RunSteps('XCS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;clear;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_XuCuxSu()
    begin
        RunSteps('XC.S', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;clear;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_ZuSu()
    begin
        RunSteps('ZS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec4;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_RuSu()
    begin
        RunSteps('RS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;print4;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_XuUuSu()
    begin
        RunSteps('XUS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;ran;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_XuSuSu()
    begin
        RunSteps('XSS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_XuSuXu()
    begin
        RunSteps('XSX', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Xu()
    begin
        RunSteps('X', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Yu()
    begin
        RunSteps('Y', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;execP;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Wu()
    begin
        RunSteps('W', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Qu()
    begin
        RunSteps('Q', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;printP;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Ru()
    begin
        RunSteps('R', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;print4;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Zu()
    begin
        RunSteps('Z', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec4;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Mu()
    begin
        RunSteps('M', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Nu()
    begin
        RunSteps('N', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;print2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_XuSu()
    begin
        RunSteps('XS', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_YuSu()
    begin
        RunSteps('YS', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;execP;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_WuSu()
    begin
        RunSteps('WS', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;print;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_QuSu()
    begin
        RunSteps('QS', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;printP;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_SuXu()
    begin
        RunSteps('SX', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_SuWu()
    begin
        RunSteps('SW', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_SuYu()
    begin
        RunSteps('SY', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;H2;execP;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_XuXu()
    begin
        RunSteps('XX', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Mu2()
    begin
        RunSteps('M2', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec2;pre [];predata [] 3;row 1;row 2;row 3;post;saved2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_UuSu()
    begin
        RunSteps('US', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;ran;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_SuUu()
    begin
        RunSteps('SU', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;H2;ran;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_VuXuSu()
    begin
        RunSteps('VXS', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;view;H2;exec;pre [Id: 1];predata [Id: 1] 1;row 1;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_VuWuSu()
    begin
        RunSteps('VWS', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;view;H2;print;pre [Id: 1];predata [Id: 1] 1;row 1;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_xXuSu()
    begin
        RunSteps('.XS', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_xYu()
    begin
        RunSteps('.Y', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;execP;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_xWu()
    begin
        RunSteps('.W', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Xu()
    begin
        RunSteps('X', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Yu()
    begin
        RunSteps('Y', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;execP;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Wu()
    begin
        RunSteps('W', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Qu()
    begin
        RunSteps('Q', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;printP;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Ru()
    begin
        RunSteps('R', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;print4;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Zu()
    begin
        RunSteps('Z', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec4;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Mu()
    begin
        RunSteps('M', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Nu()
    begin
        RunSteps('N', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;print2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_XuSu()
    begin
        RunSteps('XS', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_YuSu()
    begin
        RunSteps('YS', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;execP;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_WuSu()
    begin
        RunSteps('WS', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;print;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_QuSu()
    begin
        RunSteps('QS', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;printP;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_SuXu()
    begin
        RunSteps('SX', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_SuWu()
    begin
        RunSteps('SW', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_SuYu()
    begin
        RunSteps('SY', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;H2;execP;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_XuXu()
    begin
        RunSteps('XX', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Mu2()
    begin
        RunSteps('M2', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec2;pre [];predata [] 3;row 1;row 2;row 3;post;saved2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_UuSu()
    begin
        RunSteps('US', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;ran;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_SuUu()
    begin
        RunSteps('SU', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;H2;ran;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_VuXuSu()
    begin
        RunSteps('VXS', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;view;H2;exec;pre [Id: 1];predata [Id: 1] 1;row 1;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_VuWuSu()
    begin
        RunSteps('VWS', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;view;H2;print;pre [Id: 1];predata [Id: 1] 1;row 1;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_xXuSu()
    begin
        RunSteps('.XS', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_xYu()
    begin
        RunSteps('.Y', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;execP;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_xWu()
    begin
        RunSteps('.W', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;print;end;', Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure StepsHandler(var Rep: Report "RHX Page")
    var
        Row: Record "RHX Row";
        Item: Record "RHX Item";
        Target: Record "RHX Target" temporary;
        Trig: Record "RHX Trigger";
        Mine: Report "RHX Page";
        SameRep: Report "RHX Same";
        DiffRep: Report "RHX Diff";
        Pub: Codeunit "RHX Pub";
        OutStr: OutStream;
        Plan: Text;
        Step: Text[1];
        I: Integer;
    begin
        if Log.NextCall() > 1 then begin
            Log.Add('H2');
            InnerSteps(Rep);
            exit;
        end;
        Log.Add('H');
        Plan := Log.GetPlan();
        Row.SetRange(Id, 1);
        Item.SetRange(Id, 12);
        Target.Data.CreateOutStream(OutStr);
        I := 1;
        while I <= StrLen(Plan) do begin
            Step := CopyStr(Plan, I, 1);
            if Step = '.' then begin
                I += 1;
                Act(Rep, CopyStr(Plan, I, 1));
            end else
                case Step of
                'X':
                    begin
                        Rep.Execute('');
                        Log.Add('exec');
                    end;
                'Y':
                    begin
                        Rep.Execute('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
                        Log.Add('execP');
                    end;
                'Z':
                    begin
                        Report.Execute(Report::"RHX Page", '');
                        Log.Add('exec4');
                    end;
                'W':
                    begin
                        Rep.Print('');
                        Log.Add('print');
                    end;
                'Q':
                    begin
                        Rep.Print('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
                        Log.Add('printP');
                    end;
                'R':
                    begin
                        Report.Print(Report::"RHX Page", '');
                        Log.Add('print4');
                    end;
                'U':
                    begin
                        Rep.RunModal();
                        Log.Add('ran');
                    end;
                'M':
                    begin
                        Mine.Execute('');
                        Log.Add('exec2');
                    end;
                'N':
                    begin
                        Mine.Print('');
                        Log.Add('print2');
                    end;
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
                '2':
                    begin
                        Mine.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved2');
                    end;
                '4':
                    begin
                        Report.SaveAs(Report::"RHX Page", '', ReportFormat::Xml, OutStr);
                        Log.Add('saved4');
                    end;
        end;
            I += 1;
        end;
    end;

    local procedure Act(var Rep: Report "RHX Page"; Step: Text[1])
    var
        Row: Record "RHX Row";
        Item: Record "RHX Item";
        Target: Record "RHX Target" temporary;
        Trig: Record "RHX Trigger";
        Mine: Report "RHX Page";
        SameRep: Report "RHX Same";
        DiffRep: Report "RHX Diff";
        Pub: Codeunit "RHX Pub";
        OutStr: OutStream;
    begin
        Row.SetRange(Id, 1);
        Item.SetRange(Id, 12);
        Target.Data.CreateOutStream(OutStr);
        case Step of
                'X':
                    begin
                        Rep.Execute('');
                        Log.Add('exec');
                    end;
                'Y':
                    begin
                        Rep.Execute('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
                        Log.Add('execP');
                    end;
                'Z':
                    begin
                        Report.Execute(Report::"RHX Page", '');
                        Log.Add('exec4');
                    end;
                'W':
                    begin
                        Rep.Print('');
                        Log.Add('print');
                    end;
                'Q':
                    begin
                        Rep.Print('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
                        Log.Add('printP');
                    end;
                'R':
                    begin
                        Report.Print(Report::"RHX Page", '');
                        Log.Add('print4');
                    end;
                'U':
                    begin
                        Rep.RunModal();
                        Log.Add('ran');
                    end;
                'M':
                    begin
                        Mine.Execute('');
                        Log.Add('exec2');
                    end;
                'N':
                    begin
                        Mine.Print('');
                        Log.Add('print2');
                    end;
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
                '2':
                    begin
                        Mine.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved2');
                    end;
                '4':
                    begin
                        Report.SaveAs(Report::"RHX Page", '', ReportFormat::Xml, OutStr);
                        Log.Add('saved4');
                    end;
        end;
    end;

    local procedure InnerSteps(var Rep: Report "RHX Page")
    var
        Target: Record "RHX Target" temporary;
        Mine: Report "RHX Page";
        OutStr: OutStream;
    begin
        Target.Data.CreateOutStream(OutStr);
        case Log.GetInner() of
            'S':
                begin
                    Rep.SaveAs('', ReportFormat::Xml, OutStr);
                    Log.Add('saved.in');
                end;
            'O':
                begin
                    Report.SaveAs(Report::"RHX Page", '', ReportFormat::Xml, OutStr);
                    Log.Add('saved.in4');
                end;
            'P':
                begin
                    Mine.SaveAs('', ReportFormat::Xml, OutStr);
                    Log.Add('saved.in2');
                end;
        end;
    end;

    local procedure Start()
    var
        Row: Record "RHX Row";
        Item: Record "RHX Item";
        Trig: Record "RHX Trigger";
        I: Integer;
        Discard: Text;
    begin
        Row.DeleteAll();
        Item.DeleteAll();
        Trig.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Qty := 40 - 10 * I;
            Row.Insert();
            Item.Id := 10 + I;
            Item.Insert();
        end;
        Commit();
        Discard := Log.Take();
    end;

    local procedure RunSteps(Plan: Text; Inner: Text; InitDoes: Text; ReqWindow: Boolean; Marked: Boolean)
    var
        Row: Record "RHX Row";
    begin
        Start();
        Log.Set(Plan, Inner, InitDoes);
        asserterror
        begin
            if Marked then begin
                Row.Get(2);
                Row.Mark(true);
                Row.Get(3);
                Row.Mark(true);
                Row.MarkedOnly(true);
                Report.Run(Report::"RHX Page", ReqWindow, false, Row);
            end else
                Report.Run(Report::"RHX Page", ReqWindow);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
    end;
}
