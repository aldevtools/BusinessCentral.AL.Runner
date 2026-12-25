// What a [ReportHandler] reads that runs inside another one, and the outer one after it.
// Every expected text is the log BC 28.5 wrote for that cell; the letters of a plan are the arms of StepsHandler.

codeunit 95292 "RHX Nested Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHX Assert";
        Log: Codeunit "RHX Log";

    [Test]
    [HandlerFunctions('StepsHandler,SameHandler')]
    procedure Window_h_inS()
    begin
        RunSteps('h', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];SameHandler;S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,SameHandler')]
    procedure Window_hSu_in0()
    begin
        RunSteps('hS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];SameHandler;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,SameHandler')]
    procedure Window_Hu_inS()
    begin
        RunSteps('H', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];SameHandler;S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,SameHandler')]
    procedure Window_HuSu_in0()
    begin
        RunSteps('HS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];SameHandler;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,DiffHandler')]
    procedure Window_i_inS()
    begin
        RunSteps('i', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];DiffHandler;D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,DiffHandler')]
    procedure Window_iSu_in0()
    begin
        RunSteps('iS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];DiffHandler;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,DiffHandler')]
    procedure Window_Ju_inS()
    begin
        RunSteps('J', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];DiffHandler;D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,DiffHandler')]
    procedure Window_JuSu_in0()
    begin
        RunSteps('JS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];DiffHandler;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_j_inS()
    begin
        RunSteps('j', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_jSu_in0()
    begin
        RunSteps('jS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_k_inS()
    begin
        RunSteps('k', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_kSu_in0()
    begin
        RunSteps('kS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_m_inS()
    begin
        RunSteps('m', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_mSu_in0()
    begin
        RunSteps('mS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,SameHandler')]
    procedure Window_n_inS()
    begin
        RunSteps('n', 'S', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];SameHandler;S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,SameHandler')]
    procedure Window_nSu_in0()
    begin
        RunSteps('nS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];SameHandler;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,SameHandler')]
    procedure NoWindow_h_inS()
    begin
        RunSteps('h', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];SameHandler;S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,SameHandler')]
    procedure NoWindow_hSu_in0()
    begin
        RunSteps('hS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];SameHandler;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,SameHandler')]
    procedure NoWindow_Hu_inS()
    begin
        RunSteps('H', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];SameHandler;S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,SameHandler')]
    procedure NoWindow_HuSu_in0()
    begin
        RunSteps('HS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];SameHandler;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,DiffHandler')]
    procedure NoWindow_i_inS()
    begin
        RunSteps('i', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];DiffHandler;D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,DiffHandler')]
    procedure NoWindow_iSu_in0()
    begin
        RunSteps('iS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];DiffHandler;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,DiffHandler')]
    procedure NoWindow_Ju_inS()
    begin
        RunSteps('J', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];DiffHandler;D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,DiffHandler')]
    procedure NoWindow_JuSu_in0()
    begin
        RunSteps('JS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];DiffHandler;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_j_inS()
    begin
        RunSteps('j', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_jSu_in0()
    begin
        RunSteps('jS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_k_inS()
    begin
        RunSteps('k', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_kSu_in0()
    begin
        RunSteps('kS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_m_inS()
    begin
        RunSteps('m', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;pre [];predata [] 3;row 1;row 2;row 3;post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_mSu_in0()
    begin
        RunSteps('mS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,SameHandler')]
    procedure NoWindow_n_inS()
    begin
        RunSteps('n', 'S', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];SameHandler;S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;saved.in;back;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler,SameHandler')]
    procedure NoWindow_nSu_in0()
    begin
        RunSteps('nS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];SameHandler;back;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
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
                'S':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'h':
                    begin
                        Report.Run(Report::"RHX Same", false);
                        Log.Add('back');
                    end;
                'H':
                    begin
                        Report.Run(Report::"RHX Same", true);
                        Log.Add('back');
                    end;
                'i':
                    begin
                        Report.Run(Report::"RHX Diff", false);
                        Log.Add('back');
                    end;
                'J':
                    begin
                        Report.Run(Report::"RHX Diff", true);
                        Log.Add('back');
                    end;
                'j':
                    begin
                        Report.Run(Report::"RHX Page", false);
                        Log.Add('back');
                    end;
                'k':
                    begin
                        Report.Run(Report::"RHX Page", true);
                        Log.Add('back');
                    end;
                'm':
                    begin
                        Mine.RunModal();
                        Log.Add('back');
                    end;
                'n':
                    begin
                        SameRep.RunModal();
                        Log.Add('back');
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
                'S':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'h':
                    begin
                        Report.Run(Report::"RHX Same", false);
                        Log.Add('back');
                    end;
                'H':
                    begin
                        Report.Run(Report::"RHX Same", true);
                        Log.Add('back');
                    end;
                'i':
                    begin
                        Report.Run(Report::"RHX Diff", false);
                        Log.Add('back');
                    end;
                'J':
                    begin
                        Report.Run(Report::"RHX Diff", true);
                        Log.Add('back');
                    end;
                'j':
                    begin
                        Report.Run(Report::"RHX Page", false);
                        Log.Add('back');
                    end;
                'k':
                    begin
                        Report.Run(Report::"RHX Page", true);
                        Log.Add('back');
                    end;
                'm':
                    begin
                        Mine.RunModal();
                        Log.Add('back');
                    end;
                'n':
                    begin
                        SameRep.RunModal();
                        Log.Add('back');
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

    [ReportHandler]
    procedure SameHandler(var Rep: Report "RHX Same")
    var
        Target: Record "RHX Target" temporary;
        Mine: Report "RHX Page";
        OutStr: OutStream;
    begin
        Log.Add('SameHandler');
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

    [ReportHandler]
    procedure DiffHandler(var Rep: Report "RHX Diff")
    var
        Target: Record "RHX Target" temporary;
        Mine: Report "RHX Page";
        OutStr: OutStream;
    begin
        Log.Add('DiffHandler');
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
