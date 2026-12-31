// A SaveAs in an event subscriber the handler raises reads no MarkedOnly record. T and its orders write: no transaction with the page.
// Every expected text is the log BC 28.5 wrote for that cell; the letters of a plan are the arms of StepsHandler.

codeunit 95293 "RHX Event Tests"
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
    procedure Window_Eu()
    begin
        RunSteps('E', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;sub s;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Gu()
    begin
        RunSteps('G', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub o;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Iu()
    begin
        RunSteps('I', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub v;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Ku()
    begin
        RunSteps('K', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;sub value;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Tu()
    begin
        RunSteps('T', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_CuEu()
    begin
        RunSteps('CE', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub s;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_CuGu()
    begin
        RunSteps('CG', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub o;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_CuTu()
    begin
        RunSteps('CT', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;clear;A transaction must be started before changes can be made to the database.;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_EuSu()
    begin
        RunSteps('ES', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;sub s;raised;The object has been run. Use the function CLEAR(Report).;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_GuSu()
    begin
        RunSteps('GS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub o;raised;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_IuSu()
    begin
        RunSteps('IS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub v;raised;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_TuSu()
    begin
        RunSteps('TS', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_VuEu()
    begin
        RunSteps('VE', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;view;pre [Id: 1];predata [Id: 1] 1;row 1;post;sub s;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_xEu()
    begin
        RunSteps('.E', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;sub s;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_xTu()
    begin
        RunSteps('.T', '', '', true, true);
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;', Log.Take(), 'what ran');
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
    procedure NoWindow_Eu()
    begin
        RunSteps('E', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;sub s;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Gu()
    begin
        RunSteps('G', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub o;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Iu()
    begin
        RunSteps('I', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub v;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Ku()
    begin
        RunSteps('K', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;sub value;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Tu()
    begin
        RunSteps('T', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub table;inserted;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_CuEu()
    begin
        RunSteps('CE', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub s;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_CuGu()
    begin
        RunSteps('CG', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub o;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_CuTu()
    begin
        RunSteps('CT', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;clear;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub table;inserted;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_EuSu()
    begin
        RunSteps('ES', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;sub s;raised;The object has been run. Use the function CLEAR(Report).;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_GuSu()
    begin
        RunSteps('GS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub o;raised;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_IuSu()
    begin
        RunSteps('IS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub v;raised;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_TuSu()
    begin
        RunSteps('TS', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub table;inserted;pre [Marked: Yes];predata [Marked: Yes] 2;row 2;row 3;post;saved;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_VuEu()
    begin
        RunSteps('VE', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;view;pre [Id: 1];predata [Id: 1] 1;row 1;post;sub s;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_xEu()
    begin
        RunSteps('.E', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;pre [];predata [] 3;row 1;row 2;row 3;post;sub s;raised;end;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_xTu()
    begin
        RunSteps('.T', '', '', false, true);
        Assert.AreEqual('init [];rp.init [];H;init [];rp.init [];pre [];predata [] 3;row 1;row 2;row 3;post;sub table;inserted;end;', Log.Take(), 'what ran');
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
                'V':
                    begin
                        Rep.SetTableView(Row);
                        Log.Add('view');
                    end;
                'E':
                    begin
                        Pub.OnAsk(Rep, 's');
                        Log.Add('raised');
                    end;
                'G':
                    begin
                        Pub.OnAsk(Rep, 'o');
                        Log.Add('raised');
                    end;
                'I':
                    begin
                        Pub.OnAsk(Rep, 'v');
                        Log.Add('raised');
                    end;
                'K':
                    begin
                        Pub.OnAskValue(Rep);
                        Log.Add('raised');
                    end;
                'T':
                    begin
                        Trig.Id := 1;
                        Trig.Insert(true);
                        Log.Add('inserted');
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
                'V':
                    begin
                        Rep.SetTableView(Row);
                        Log.Add('view');
                    end;
                'E':
                    begin
                        Pub.OnAsk(Rep, 's');
                        Log.Add('raised');
                    end;
                'G':
                    begin
                        Pub.OnAsk(Rep, 'o');
                        Log.Add('raised');
                    end;
                'I':
                    begin
                        Pub.OnAsk(Rep, 'v');
                        Log.Add('raised');
                    end;
                'K':
                    begin
                        Pub.OnAskValue(Rep);
                        Log.Add('raised');
                    end;
                'T':
                    begin
                        Trig.Id := 1;
                        Trig.Insert(true);
                        Log.Add('inserted');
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
