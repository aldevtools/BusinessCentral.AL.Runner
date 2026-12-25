// Execute and Print with parameters in a [ReportHandler]: the handler that runs again does not see them.
// Every expected text is the log BC 28.5 wrote for that cell; the letters of a plan are the arms of StepsHandler.

codeunit 95296 "RHX Parameter Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHX Assert";
        Log: Codeunit "RHX Log";

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_y_inS()
    begin
        RunSteps('y', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;execF;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_q_inS()
    begin
        RunSteps('q', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;printF;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_z_inS()
    begin
        RunSteps('z', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;exec4F;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_r_inS()
    begin
        RunSteps('r', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;print4F;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_ySu_in0()
    begin
        RunSteps('yS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;execF;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_qSu_in0()
    begin
        RunSteps('qS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;printF;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_zSu_in0()
    begin
        RunSteps('zS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec4F;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_xy_inS()
    begin
        RunSteps('.y', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;execF;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Xu_inS()
    begin
        RunSteps('X', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Su_in0()
    begin
        RunSteps('S', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_XuSu_inS()
    begin
        RunSteps('XS', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;exec;The object has been run. Use the function CLEAR(Report).;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_y_inS()
    begin
        RunSteps('y', 'S', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;execF;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_q_inS()
    begin
        RunSteps('q', 'S', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;printF;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_z_inS()
    begin
        RunSteps('z', 'S', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;exec4F;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_r_inS()
    begin
        RunSteps('r', 'S', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;print4F;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_ySu_in0()
    begin
        RunSteps('yS', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;execF;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_qSu_in0()
    begin
        RunSteps('qS', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;printF;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_zSu_in0()
    begin
        RunSteps('zS', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec4F;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_xy_inS()
    begin
        RunSteps('.y', 'S', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;execF;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Xu_inS()
    begin
        RunSteps('X', 'S', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Su_in0()
    begin
        RunSteps('S', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_XuSu_inS()
    begin
        RunSteps('XS', 'S', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;exec;The object has been run. Use the function CLEAR(Report).;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_y_inS()
    begin
        RunSteps('y', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;execF;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_q_inS()
    begin
        RunSteps('q', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;printF;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_z_inS()
    begin
        RunSteps('z', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;exec4F;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_r_inS()
    begin
        RunSteps('r', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;print4F;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_ySu_in0()
    begin
        RunSteps('yS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;execF;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_qSu_in0()
    begin
        RunSteps('qS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;printF;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_zSu_in0()
    begin
        RunSteps('zS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec4F;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_xy_inS()
    begin
        RunSteps('.y', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;execF;end;', Log.Take(), 'what ran');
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
    procedure NoWindow_Su_in0()
    begin
        RunSteps('S', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_XuSu_inS()
    begin
        RunSteps('XS', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;exec;The object has been run. Use the function CLEAR(Report).;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_y_inS()
    begin
        RunSteps('y', 'S', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;execF;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_q_inS()
    begin
        RunSteps('q', 'S', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;printF;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_z_inS()
    begin
        RunSteps('z', 'S', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;exec4F;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_r_inS()
    begin
        RunSteps('r', 'S', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;print4F;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_ySu_in0()
    begin
        RunSteps('yS', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;execF;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_qSu_in0()
    begin
        RunSteps('qS', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;printF;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_zSu_in0()
    begin
        RunSteps('zS', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec4F;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_xy_inS()
    begin
        RunSteps('.y', 'S', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;execF;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Xu_inS()
    begin
        RunSteps('X', 'S', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Su_in0()
    begin
        RunSteps('S', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_XuSu_inS()
    begin
        RunSteps('XS', 'S', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;exec;The object has been run. Use the function CLEAR(Report).;', Log.Take(), 'what ran');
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
                'y':
                    begin
                        Rep.Execute('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1) WHERE(Field1=1(2))</DataItem></DataItems></ReportParameters>');
                        Log.Add('execF');
                    end;
                'q':
                    begin
                        Rep.Print('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1) WHERE(Field1=1(2))</DataItem></DataItems></ReportParameters>');
                        Log.Add('printF');
                    end;
                'z':
                    begin
                        Report.Execute(Report::"RHX Page", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1) WHERE(Field1=1(2))</DataItem></DataItems></ReportParameters>');
                        Log.Add('exec4F');
                    end;
                'r':
                    begin
                        Report.Print(Report::"RHX Page", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1) WHERE(Field1=1(2))</DataItem></DataItems></ReportParameters>');
                        Log.Add('print4F');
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
                'X':
                    begin
                        Rep.Execute('');
                        Log.Add('exec');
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
                'y':
                    begin
                        Rep.Execute('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1) WHERE(Field1=1(2))</DataItem></DataItems></ReportParameters>');
                        Log.Add('execF');
                    end;
                'q':
                    begin
                        Rep.Print('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1) WHERE(Field1=1(2))</DataItem></DataItems></ReportParameters>');
                        Log.Add('printF');
                    end;
                'z':
                    begin
                        Report.Execute(Report::"RHX Page", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1) WHERE(Field1=1(2))</DataItem></DataItems></ReportParameters>');
                        Log.Add('exec4F');
                    end;
                'r':
                    begin
                        Report.Print(Report::"RHX Page", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RHX Page" id="95019"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1) WHERE(Field1=1(2))</DataItem></DataItems></ReportParameters>');
                        Log.Add('print4F');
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
                'X':
                    begin
                        Rep.Execute('');
                        Log.Add('exec');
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
