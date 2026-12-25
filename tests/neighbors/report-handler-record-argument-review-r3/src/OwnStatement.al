// Review round 3: a SaveAs statement of the [ReportHandler] itself (capital letter) reads the MarkedOnly record of the static
// run, one in a procedure it calls (small letter) does not. Every expected text is the log BC 28.5 wrote for that cell.
codeunit 95342 "RHV Own Statement Tests"
{
    Subtype = Test;

    var
        Rep3: Report "RHV Frame";
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Sh()
    begin
        RunSteps('S', true, 'init;rp.init [];H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_sp()
    begin
        RunSteps('s', true, 'init;rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_npSh()
    begin
        RunSteps('nS', true, 'init;rp.init [];H;nothing;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_xpSh()
    begin
        RunSteps('xS', true, 'init;rp.init [];H;called;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_qp()
    begin
        RunSteps('q', true, 'init;rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_kp()
    begin
        RunSteps('k', true, 'init;rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_tp()
    begin
        RunSteps('t', true, 'init;rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_zp()
    begin
        RunSteps('z', true, 'init;rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_cpSh()
    begin
        RunSteps('cS', true, 'init;rp.init [];H;clear;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Chsp()
    begin
        RunSteps('Cs', true, 'init;rp.init [];H;clear;init;rp.init [];pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_cpsp()
    begin
        RunSteps('cs', true, 'init;rp.init [];H;clear;init;rp.init [];pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_npChSh()
    begin
        RunSteps('nCS', true, 'init;rp.init [];H;nothing;clear;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_ChnpSh()
    begin
        RunSteps('CnS', true, 'init;rp.init [];H;clear;nothing;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_vpSh()
    begin
        RunSteps('vS', true, 'init;rp.init [];H;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Vhsp()
    begin
        RunSteps('Vs', true, 'init;rp.init [];H;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_vpsp()
    begin
        RunSteps('vs', true, 'init;rp.init [];H;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_cpVhSh()
    begin
        RunSteps('cVS', true, 'init;rp.init [];H;clear;init;rp.init [];view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_ChvpSh()
    begin
        RunSteps('CvS', true, 'init;rp.init [];H;clear;init;rp.init [];view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_ChVhsp()
    begin
        RunSteps('CVs', true, 'init;rp.init [];H;clear;init;rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_cpvpSh()
    begin
        RunSteps('cvS', true, 'init;rp.init [];H;clear;init;rp.init [];view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_cpvpsp()
    begin
        RunSteps('cvs', true, 'init;rp.init [];H;clear;init;rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Chvpsp()
    begin
        RunSteps('Cvs', true, 'init;rp.init [];H;clear;init;rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_cpVhsp()
    begin
        RunSteps('cVs', true, 'init;rp.init [];H;clear;init;rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_spChSh()
    begin
        RunSteps('sCS', true, 'init;rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;clear;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_ShChsp()
    begin
        RunSteps('SCs', true, 'init;rp.init [];H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;init;rp.init [];pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_spcpSh()
    begin
        RunSteps('scS', true, 'init;rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;clear;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Shcpsp()
    begin
        RunSteps('Scs', true, 'init;rp.init [];H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;init;rp.init [];pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_ShcpSh()
    begin
        RunSteps('ScS', true, 'init;rp.init [];H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_spChsp()
    begin
        RunSteps('sCs', true, 'init;rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;clear;init;rp.init [];pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_fpSh()
    begin
        RunSteps('fS', true, 'init;rp.init [];H;off;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Fhsp()
    begin
        RunSteps('Fs', true, 'init;rp.init [];H;off;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_opSh()
    begin
        RunSteps('oS', true, 'init;rp.init [];H;id Report 95315;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_ChfpSh()
    begin
        RunSteps('CfS', true, 'init;rp.init [];H;clear;init;rp.init [];off;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_ChFhsp()
    begin
        RunSteps('CFs', true, 'init;rp.init [];H;clear;init;rp.init [];off;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_cpfpSh()
    begin
        RunSteps('cfS', true, 'init;rp.init [];H;clear;init;rp.init [];off;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Ph()
    begin
        RunSteps('P', true, 'init;rp.init [];H;rp.open;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_pp()
    begin
        RunSteps('p', true, 'init;rp.init [];H;rp.open;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Chpp()
    begin
        RunSteps('Cp', true, 'init;rp.init [];H;clear;init;rp.init [];rp.open;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_cpPh()
    begin
        RunSteps('cP', true, 'init;rp.init [];H;clear;init;rp.init [];rp.open;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_2()
    begin
        RunSteps('2', true, 'init;rp.init [];H;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved2;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_3()
    begin
        RunSteps('3', true, 'init;rp.init [];H;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved3;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_4()
    begin
        RunSteps('4', true, 'init;rp.init [];H;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved4;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_5()
    begin
        RunSteps('5', true, 'init;rp.init [];H;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved5;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_2Sh()
    begin
        RunSteps('2S', true, 'init;rp.init [];H;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved2;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Sh2()
    begin
        RunSteps('S2', true, 'init;rp.init [];H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved2;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_2sp()
    begin
        RunSteps('2s', true, 'init;rp.init [];H;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved2;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_4Sh()
    begin
        RunSteps('4S', true, 'init;rp.init [];H;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved4;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_5Sh()
    begin
        RunSteps('5S', true, 'init;rp.init [];H;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved5;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Ch2()
    begin
        RunSteps('C2', true, 'init;rp.init [];H;clear;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved2;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_npVhSh()
    begin
        RunSteps('nVS', true, 'init;rp.init [];H;nothing;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_VhnpSh()
    begin
        RunSteps('VnS', true, 'init;rp.init [];H;view;nothing;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Sh()
    begin
        RunSteps('S', false, 'init;rp.init [];H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_sp()
    begin
        RunSteps('s', false, 'init;rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_npSh()
    begin
        RunSteps('nS', false, 'init;rp.init [];H;nothing;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_cpSh()
    begin
        RunSteps('cS', false, 'init;rp.init [];H;clear;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Chsp()
    begin
        RunSteps('Cs', false, 'init;rp.init [];H;clear;init;rp.init [];pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_vpSh()
    begin
        RunSteps('vS', false, 'init;rp.init [];H;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Vhsp()
    begin
        RunSteps('Vs', false, 'init;rp.init [];H;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_cpVhSh()
    begin
        RunSteps('cVS', false, 'init;rp.init [];H;clear;init;rp.init [];view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_ChVhsp()
    begin
        RunSteps('CVs', false, 'init;rp.init [];H;clear;init;rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_2()
    begin
        RunSteps('2', false, 'init;rp.init [];H;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved2;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_4()
    begin
        RunSteps('4', false, 'init;rp.init [];H;init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved4;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_kp()
    begin
        RunSteps('k', false, 'init;rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Ph()
    begin
        RunSteps('P', false, 'init;rp.init [];H;rp.open;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_pp()
    begin
        RunSteps('p', false, 'init;rp.init [];H;rp.open;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_xpSh()
    begin
        RunSteps('xS', false, 'init;rp.init [];H;called;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('BareHandler')]
    procedure Window_Bare()
    begin
        RunSteps('', true, 'init;rp.init [];pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;');
    end;

    local procedure RunSteps(Plan: Text; ReqWindow: Boolean; Expected: Text)
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan(Plan);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Frame", ReqWindow, false, Row);
        Assert.AreEqual(Expected, Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure BareHandler(var Rep: Report "RHV Frame")
    var
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
    begin
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
    end;

    [ReportHandler]
    procedure StepsHandler(var Rep: Report "RHV Frame")
    var
        Rep2: Report "RHV Frame";
        Other: Codeunit "RHV Saver";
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
                'P':
                    begin
                        Rep.SaveAs('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHV Frame" id="95315"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>', ReportFormat::Xml, OutStr);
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
                'F':
                    begin
                        Rep.UseRequestPage(false);
                        Log.Add('off');
                    end;
                'O':
                    begin
                        Log.Add('id ' + Rep.ObjectId(false));
                    end;
                's', 'p', 'c', 'v', 'f', 'o', 'n':
                    Act(Rep, Format(Plan[I]));
                'x':
                    Nothing();
                'q':
                    DoVal(Rep, 's');
                'k':
                    Other.DoThere(Rep, 's');
                't':
                    if not TryAct(Rep, 's') then
                        Log.Add(GetLastErrorText());
                'z':
                    Deeper(Rep);
                '2':
                    begin
                        Rep2.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved2');
                    end;
                '3':
                    begin
                        Rep3.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved3');
                    end;
                '4':
                    begin
                        Report.SaveAs(Report::"RHV Frame", '', ReportFormat::Xml, OutStr);
                        Log.Add('saved4');
                    end;
                '5':
                    begin
                        Rep2.SetTableView(Row);
                        Rep2.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved5');
                    end;
            end;
    end;

    local procedure Nothing()
    begin
        Log.Add('called');
    end;

    local procedure Deeper(var Rep: Report "RHV Frame")
    begin
        Act(Rep, 's');
    end;

    local procedure Act(var Rep: Report "RHV Frame"; Step: Text[1])
    var
        Row: Record "RHV Row";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
    begin
        Row.SetRange(Id, 1);
        Target.Data.CreateOutStream(OutStr);
        case Step of
                's':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'p':
                    begin
                        Rep.SaveAs('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHV Frame" id="95315"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'c':
                    begin
                        Clear(Rep);
                        Log.Add('clear');
                    end;
                'v':
                    begin
                        Rep.SetTableView(Row);
                        Log.Add('view');
                    end;
                'f':
                    begin
                        Rep.UseRequestPage(false);
                        Log.Add('off');
                    end;
                'o':
                    begin
                        Log.Add('id ' + Rep.ObjectId(false));
                    end;
                'n':
                    Log.Add('nothing');
        end;
    end;

    local procedure DoVal(Rep: Report "RHV Frame"; Step: Text[1])
    var
        Row: Record "RHV Row";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
    begin
        Row.SetRange(Id, 1);
        Target.Data.CreateOutStream(OutStr);
        case Step of
                's':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'p':
                    begin
                        Rep.SaveAs('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHV Frame" id="95315"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'c':
                    begin
                        Clear(Rep);
                        Log.Add('clear');
                    end;
                'v':
                    begin
                        Rep.SetTableView(Row);
                        Log.Add('view');
                    end;
                'f':
                    begin
                        Rep.UseRequestPage(false);
                        Log.Add('off');
                    end;
                'o':
                    begin
                        Log.Add('id ' + Rep.ObjectId(false));
                    end;
                'n':
                    Log.Add('nothing');
        end;
    end;

    [TryFunction]
    local procedure TryAct(var Rep: Report "RHV Frame"; Step: Text[1])
    var
        Row: Record "RHV Row";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
    begin
        Row.SetRange(Id, 1);
        Target.Data.CreateOutStream(OutStr);
        case Step of
                's':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'p':
                    begin
                        Rep.SaveAs('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHV Frame" id="95315"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'c':
                    begin
                        Clear(Rep);
                        Log.Add('clear');
                    end;
                'v':
                    begin
                        Rep.SetTableView(Row);
                        Log.Add('view');
                    end;
                'f':
                    begin
                        Rep.UseRequestPage(false);
                        Log.Add('off');
                    end;
                'o':
                    begin
                        Log.Add('id ' + Rep.ObjectId(false));
                    end;
                'n':
                    Log.Add('nothing');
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

codeunit 95303 "RHV Saver"
{
    var
        Log: Codeunit "RHV Log";

    procedure DoThere(var Rep: Report "RHV Frame"; Step: Text[1])
    var
        Row: Record "RHV Row";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
    begin
        Row.SetRange(Id, 1);
        Target.Data.CreateOutStream(OutStr);
        case Step of
                's':
                    begin
                        Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'p':
                    begin
                        Rep.SaveAs('<?xml version="1.0" standalone="yes"?><ReportParameters name="RHV Frame" id="95315"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>', ReportFormat::Xml, OutStr);
                        Log.Add('saved');
                    end;
                'c':
                    begin
                        Clear(Rep);
                        Log.Add('clear');
                    end;
                'v':
                    begin
                        Rep.SetTableView(Row);
                        Log.Add('view');
                    end;
                'f':
                    begin
                        Rep.UseRequestPage(false);
                        Log.Add('off');
                    end;
                'o':
                    begin
                        Log.Add('id ' + Rep.ObjectId(false));
                    end;
                'n':
                    Log.Add('nothing');
        end;
    end;
}
