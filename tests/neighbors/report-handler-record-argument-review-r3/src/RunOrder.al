report 95031 "RHX Bare"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RHX Row")
        {
            column(Id_Row; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('B:predata [' + Row.GetFilters() + '] ' + Format(Row.Count()));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('B:row ' + Format(Row.Id));
            end;
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('B:init [' + Row.GetFilters() + ']');
    end;

    trigger OnPreReport()
    begin
        Log.Add('B:pre [' + Row.GetFilters() + ']');
    end;

    trigger OnPostReport()
    begin
        Log.Add('B:post');
    end;

    procedure ViewNow(): Text
    begin
        exit('[' + Row.GetFilters() + ']');
    end;

    var
        Log: Codeunit "RHX Log";
}

codeunit 95290 "RHX Run Order Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHX Assert";
        Log: Codeunit "RHX Log";

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Clear_RunModal_SaveAs()
    begin
        RunSteps('CUS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];H2;ran;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Marked_Clear_RunModal_SaveAs()
    begin
        RunSteps('CUS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];H2;ran;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Run_SaveAs()
    begin
        RunSteps('oS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;run;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Marked_Run_SaveAs()
    begin
        RunSteps('oS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;run;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Clear_Run_SaveAs()
    begin
        RunSteps('CoS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];H2;run;init [];rp.init [];pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Marked_Clear_Run_SaveAs()
    begin
        RunSteps('CoS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];H2;run;init [];rp.init [];pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_RequestPage_SaveAs()
    begin
        RunSteps('qS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;rrp [];pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Marked_RequestPage_SaveAs()
    begin
        RunSteps('qS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;H2;rrp [];pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Clear_RequestPage_SaveAs()
    begin
        RunSteps('CqS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];H2;rrp [];pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_StaticRequestPage_SaveAs()
    begin
        RunSteps('rS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;rrp4 [];pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_OtherRun_SaveAs()
    begin
        RunSteps('BS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;run2;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_RunModal_OtherSaveAs()
    begin
        RunSteps('U2', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;ran;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Run_OtherSaveAs()
    begin
        RunSteps('o2', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;run;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Run_Clear_SaveAs()
    begin
        RunSteps('oCS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;H2;run;clear;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_UseNoPage_RunModal_SaveAs()
    begin
        RunSteps('0US', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;nopage;H2;ran;pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Clear_RunModal_OtherSaveAs()
    begin
        RunSteps('CU2', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];H2;ran;init [];rp.init [];pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Execute_Run()
    begin
        RunSteps('Xo', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Execute_Run()
    begin
        RunSteps('Xo', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Print_Run()
    begin
        RunSteps('Wo', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;print;H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Print_Run()
    begin
        RunSteps('Wo', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;print;H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Run_Run()
    begin
        RunSteps('oo', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;run;init [];rp.init [];H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Run_Run()
    begin
        RunSteps('oo', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;run;init [];rp.init [];H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_RunModal_Run()
    begin
        RunSteps('Uo', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;ran;H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_RunModal_Run()
    begin
        RunSteps('Uo', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;H2;ran;H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_SaveAs_Run()
    begin
        RunSteps('So', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_SaveAs_Run()
    begin
        RunSteps('So', '', '', false, false);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Run_RunModal()
    begin
        RunSteps('oU', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;run;init [];rp.init [];H2;ran;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Run_Execute()
    begin
        RunSteps('oX', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;run;init [];rp.init [];H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Run_Print()
    begin
        RunSteps('oW', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;run;init [];rp.init [];H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_RunModal_RunModal()
    begin
        RunSteps('UU', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;ran;H2;ran;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_RunModal_Print()
    begin
        RunSteps('UW', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;ran;H2;print;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_OtherExecute_OtherRun()
    begin
        RunSteps('MB', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];H2;exec2;H2;run2;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Execute_Clear_Run()
    begin
        RunSteps('XCo', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;clear;init [];rp.init [];H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Print_RunModal()
    begin
        RunSteps('WU', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;print;H2;ran;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Print_Execute()
    begin
        RunSteps('WX', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;print;H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_UseNoPage_Run()
    begin
        RunSteps('0o', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;nopage;H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Execute_UseNoPage_Run()
    begin
        RunSteps('X0o', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;nopage;H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_RequestPage_Run()
    begin
        RunSteps('qo', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;rrp [];H2;run;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_RequestPage_RunModal()
    begin
        RunSteps('qU', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;rrp [];H2;ran;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_RequestPage_Execute()
    begin
        RunSteps('qX', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;rrp [];H2;exec;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_RequestPage_SaveAs()
    begin
        RunSteps('qS', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;rrp [];pre [];predata [] 3;row 1;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_RequestPage_RequestPage()
    begin
        RunSteps('qq', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;rrp [];H2;rrp [];end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Run_RequestPage()
    begin
        RunSteps('oq', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;run;init [];rp.init [];H2;rrp [];end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_RunModal_RequestPage()
    begin
        RunSteps('Uq', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;ran;H2;rrp [];end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Execute_RequestPage()
    begin
        RunSteps('Xq', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;H2;exec;H2;rrp [];end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_SaveAs_RequestPage()
    begin
        RunSteps('Sq', '', '', true, false);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;H2;rrp [];end;', Log.Take(), 'what ran');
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
                'W':
                    begin
                        Rep.Print('');
                        Log.Add('print');
                    end;
                'U':
                    begin
                        Rep.RunModal();
                        Log.Add('ran');
                    end;
                'o':
                    begin
                        Rep.Run();
                        Log.Add('run');
                    end;
                'q':
                    begin
                        Log.Add('rrp [' + Rep.RunRequestPage() + ']');
                    end;
                'r':
                    begin
                        Log.Add('rrp4 [' + Report.RunRequestPage(Report::"RHX Page") + ']');
                    end;
                '0':
                    begin
                        Rep.UseRequestPage(false);
                        Log.Add('nopage');
                    end;
                'B':
                    begin
                        Mine.Run();
                        Log.Add('run2');
                    end;
                '2':
                    begin
                        Mine.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved2');
                    end;
                'M':
                    begin
                        Mine.Execute('');
                        Log.Add('exec2');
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
                'W':
                    begin
                        Rep.Print('');
                        Log.Add('print');
                    end;
                'U':
                    begin
                        Rep.RunModal();
                        Log.Add('ran');
                    end;
                'o':
                    begin
                        Rep.Run();
                        Log.Add('run');
                    end;
                'q':
                    begin
                        Log.Add('rrp [' + Rep.RunRequestPage() + ']');
                    end;
                'r':
                    begin
                        Log.Add('rrp4 [' + Report.RunRequestPage(Report::"RHX Page") + ']');
                    end;
                '0':
                    begin
                        Rep.UseRequestPage(false);
                        Log.Add('nopage');
                    end;
                'B':
                    begin
                        Mine.Run();
                        Log.Add('run2');
                    end;
                '2':
                    begin
                        Mine.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved2');
                    end;
                'M':
                    begin
                        Mine.Execute('');
                        Log.Add('exec2');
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
