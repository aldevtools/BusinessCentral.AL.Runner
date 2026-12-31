// A SaveAs of another report in the handler never reads the MarkedOnly record of the run. Not here: f, g, fSu, gSu, xf (issue 11933).
// Every expected text is the log BC 28.5 wrote for that cell; the letters of a plan are the arms of StepsHandler.

codeunit 95291 "RHX Other Report Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHX Assert";
        Log: Codeunit "RHX Log";

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Su()
    begin
        RunSteps('S', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_a()
    begin
        RunSteps('a', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_b()
    begin
        RunSteps('b', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS4;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_d()
    begin
        RunSteps('d', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_e()
    begin
        RunSteps('e', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD4;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_aSu()
    begin
        RunSteps('aS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_bSu()
    begin
        RunSteps('bS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS4;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_dSu()
    begin
        RunSteps('dS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_eSu()
    begin
        RunSteps('eS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD4;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Sua()
    begin
        RunSteps('Sa', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Sud()
    begin
        RunSteps('Sd', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_xa()
    begin
        RunSteps('.a', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_xd()
    begin
        RunSteps('.d', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_xaSu()
    begin
        RunSteps('.aS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_xdSu()
    begin
        RunSteps('.dS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Su()
    begin
        RunSteps('S', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_a()
    begin
        RunSteps('a', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_b()
    begin
        RunSteps('b', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS4;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_d()
    begin
        RunSteps('d', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_e()
    begin
        RunSteps('e', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD4;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_aSu()
    begin
        RunSteps('aS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_bSu()
    begin
        RunSteps('bS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS4;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_dSu()
    begin
        RunSteps('dS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_eSu()
    begin
        RunSteps('eS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD4;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Sua()
    begin
        RunSteps('Sa', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Sud()
    begin
        RunSteps('Sd', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_xa()
    begin
        RunSteps('.a', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_xd()
    begin
        RunSteps('.d', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_xaSu()
    begin
        RunSteps('.aS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;S:init [];S:rp.init [];S:pre [];S:predata [] 3;S:row 1;S:row 2;S:row 3;S:post;savedS;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_xdSu()
    begin
        RunSteps('.dS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;D:init [];D:rp.init [];D:pre [];D:predata [] 3;D:row 11;D:row 12;D:row 13;D:post;savedD;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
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
                'a':
                    begin
                        SameRep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('savedS');
                    end;
                'b':
                    begin
                        Report.SaveAs(Report::"RHX Same", '', ReportFormat::Xml, OutStr);
                        Log.Add('savedS4');
                    end;
                'd':
                    begin
                        DiffRep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('savedD');
                    end;
                'e':
                    begin
                        Report.SaveAs(Report::"RHX Diff", '', ReportFormat::Xml, OutStr);
                        Log.Add('savedD4');
                    end;
                'f':
                    begin
                        SameRep.SetTableView(Row);
                        SameRep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('savedSv');
                    end;
                'g':
                    begin
                        DiffRep.SetTableView(Item);
                        DiffRep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('savedDv');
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
                'a':
                    begin
                        SameRep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('savedS');
                    end;
                'b':
                    begin
                        Report.SaveAs(Report::"RHX Same", '', ReportFormat::Xml, OutStr);
                        Log.Add('savedS4');
                    end;
                'd':
                    begin
                        DiffRep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('savedD');
                    end;
                'e':
                    begin
                        Report.SaveAs(Report::"RHX Diff", '', ReportFormat::Xml, OutStr);
                        Log.Add('savedD4');
                    end;
                'f':
                    begin
                        SameRep.SetTableView(Row);
                        SameRep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('savedSv');
                    end;
                'g':
                    begin
                        DiffRep.SetTableView(Item);
                        DiffRep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('savedDv');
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
