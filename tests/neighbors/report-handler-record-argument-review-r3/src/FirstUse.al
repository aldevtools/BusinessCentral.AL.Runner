// Review round 3: which use of a report variable runs OnInitReport and the OnInit of the request page, in a procedure the
// [ReportHandler] calls. Every expected text is the log BC 28.5 wrote for that cell.
codeunit 95340 "RHV First Use Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CVS()
    begin
        RunSteps('CVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CVVS()
    begin
        RunSteps('CVVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];view;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CBS()
    begin
        RunSteps('CBS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];bad The RHV Page report does not have a DataItem that uses the table (Table 95311 RHV Other) specified in the function SetTableView.;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CBVS()
    begin
        RunSteps('CBVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];bad The RHV Page report does not have a DataItem that uses the table (Table 95311 RHV Other) specified in the function SetTableView.;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CVBS()
    begin
        RunSteps('CVBS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];view;bad The RHV Page report does not have a DataItem that uses the table (Table 95311 RHV Other) specified in the function SetTableView.;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_BS()
    begin
        RunSteps('BS', 'Log', true, true, 'init [];rp.init [];H;bad The RHV Page report does not have a DataItem that uses the table (Table 95311 RHV Other) specified in the function SetTableView.;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_VBS()
    begin
        RunSteps('VBS', 'Log', true, true, 'init [];rp.init [];H;view;bad The RHV Page report does not have a DataItem that uses the table (Table 95311 RHV Other) specified in the function SetTableView.;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_SCVS()
    begin
        RunSteps('SCVS', 'Log', true, true, 'init [];rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;clear;init [];rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CCVS()
    begin
        RunSteps('CCVS', 'Log', true, true, 'init [];rp.init [];H;clear;clear;init [];rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CFS()
    begin
        RunSteps('CFS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CTS()
    begin
        RunSteps('CTS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];on;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CFVS()
    begin
        RunSteps('CFVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CTVS()
    begin
        RunSteps('CTVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];on;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CVFS()
    begin
        RunSteps('CVFS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];view;off;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CVTS()
    begin
        RunSteps('CVTS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];view;on;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CTFVS()
    begin
        RunSteps('CTFVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];on;off;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CGS()
    begin
        RunSteps('CGS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];flag true;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CGVS()
    begin
        RunSteps('CGVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];flag true;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CFGVS()
    begin
        RunSteps('CFGVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;flag false;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_FS()
    begin
        RunSteps('FS', 'Log', true, true, 'init [];rp.init [];H;off;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_TS()
    begin
        RunSteps('TS', 'Log', true, true, 'init [];rp.init [];H;on;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_FVS()
    begin
        RunSteps('FVS', 'Log', true, true, 'init [];rp.init [];H;off;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_TVS()
    begin
        RunSteps('TVS', 'Log', true, true, 'init [];rp.init [];H;on;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_SCFVS()
    begin
        RunSteps('SCFVS', 'Log', true, true, 'init [];rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;clear;init [];rp.init [];off;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_SCTVS()
    begin
        RunSteps('SCTVS', 'Log', true, true, 'init [];rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;clear;init [];rp.init [];on;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CPS()
    begin
        RunSteps('CPS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];proc [] Id true;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CPVS()
    begin
        RunSteps('CPVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];proc [] Id true;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CPFVS()
    begin
        RunSteps('CPFVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];proc [] Id true;off;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CFPS()
    begin
        RunSteps('CFPS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;proc [] Id true;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CFPVS()
    begin
        RunSteps('CFPVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;proc [] Id true;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CVPS()
    begin
        RunSteps('CVPS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];view;proc [] Id true;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CFBS()
    begin
        RunSteps('CFBS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;bad The RHV Page report does not have a DataItem that uses the table (Table 95311 RHV Other) specified in the function SetTableView.;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_COS()
    begin
        RunSteps('COS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];id Report 95310;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_COVS()
    begin
        RunSteps('COVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];id Report 95310;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CFCVS()
    begin
        RunSteps('CFCVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;clear;init [];rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CVCFVS()
    begin
        RunSteps('CVCFVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];view;clear;init [];rp.init [];off;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CRVS()
    begin
        RunSteps('CRVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];H2;ran;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CFRVS()
    begin
        RunSteps('CFRVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;H2;ran;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CFFVS()
    begin
        RunSteps('CFFVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;off;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Log_CVPVS()
    begin
        RunSteps('CVPVS', 'Log', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];view;proc [] Id true;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Id_VS()
    begin
        RunSteps('VS', 'Id', true, true, 'init [];rp.init [];H;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Id_CS()
    begin
        RunSteps('CS', 'Id', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Id_CVS()
    begin
        RunSteps('CVS', 'Id', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Id_CVVS()
    begin
        RunSteps('CVVS', 'Id', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];view;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Id_CFVS()
    begin
        RunSteps('CFVS', 'Id', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Id_CTVS()
    begin
        RunSteps('CTVS', 'Id', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];on;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Id_CFS()
    begin
        RunSteps('CFS', 'Id', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Id_CPVS()
    begin
        RunSteps('CPVS', 'Id', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];proc [Id: 2] Id true;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Id_CBS()
    begin
        RunSteps('CBS', 'Id', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];bad The RHV Page report does not have a DataItem that uses the table (Table 95311 RHV Other) specified in the function SetTableView.;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Id_CGVS()
    begin
        RunSteps('CGVS', 'Id', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];flag true;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Qty_VS()
    begin
        RunSteps('VS', 'Qty', true, true, 'init [];rp.init [];H;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Qty_CS()
    begin
        RunSteps('CS', 'Qty', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Qty_CVS()
    begin
        RunSteps('CVS', 'Qty', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Qty_CVVS()
    begin
        RunSteps('CVVS', 'Qty', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];view;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Qty_CFVS()
    begin
        RunSteps('CFVS', 'Qty', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Qty_CTVS()
    begin
        RunSteps('CTVS', 'Qty', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];on;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Qty_CFS()
    begin
        RunSteps('CFS', 'Qty', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Qty_CPVS()
    begin
        RunSteps('CPVS', 'Qty', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];proc [Qty: 20..30] Id true;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Qty_CBS()
    begin
        RunSteps('CBS', 'Qty', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];bad The RHV Page report does not have a DataItem that uses the table (Table 95311 RHV Other) specified in the function SetTableView.;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Marked_Qty_CGVS()
    begin
        RunSteps('CGVS', 'Qty', true, true, 'init [];rp.init [];H;clear;init [];rp.init [];flag true;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Marked_Log_CVS()
    begin
        RunSteps('CVS', 'Log', false, true, 'init [];rp.init [];H;clear;init [];rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Marked_Log_CBS()
    begin
        RunSteps('CBS', 'Log', false, true, 'init [];rp.init [];H;clear;init [];rp.init [];bad The RHV Page report does not have a DataItem that uses the table (Table 95311 RHV Other) specified in the function SetTableView.;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Marked_Log_SCVS()
    begin
        RunSteps('SCVS', 'Log', false, true, 'init [];rp.init [];H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;clear;init [];rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Marked_Log_CFS()
    begin
        RunSteps('CFS', 'Log', false, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Marked_Log_CFVS()
    begin
        RunSteps('CFVS', 'Log', false, true, 'init [];rp.init [];H;clear;init [];rp.init [];off;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Marked_Log_CTVS()
    begin
        RunSteps('CTVS', 'Log', false, true, 'init [];rp.init [];H;clear;init [];rp.init [];on;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Marked_Log_CGVS()
    begin
        RunSteps('CGVS', 'Log', false, true, 'init [];rp.init [];H;clear;init [];rp.init [];flag true;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Marked_Log_CPVS()
    begin
        RunSteps('CPVS', 'Log', false, true, 'init [];rp.init [];H;clear;init [];rp.init [];proc [] Id true;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Log_CS()
    begin
        RunSteps('CS', 'Log', true, false, 'init [];rp.init [];H;clear;init [];rp.init [];pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Window_Plain_Log_VS()
    begin
        RunSteps('VS', 'Log', true, false, 'init [];rp.init [];H;view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure NoWindow_Plain_Log_CS()
    begin
        RunSteps('CS', 'Log', false, false, 'init [];rp.init [];H;clear;init [];rp.init [];pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;');
    end;

    local procedure RunSteps(Plan: Text; InitDoes: Text; ReqWindow: Boolean; Marked: Boolean; Expected: Text)
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan(Plan);
        Log.SetInitDoes(InitDoes);
        if Marked then begin
            Row.Get(2);
            Row.Mark(true);
            Row.Get(3);
            Row.Mark(true);
            Row.MarkedOnly(true);
            Report.Run(Report::"RHV Page", ReqWindow, false, Row);
        end else
            Report.Run(Report::"RHV Page", ReqWindow);
        Assert.AreEqual(Expected, Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure StepsHandler(var Rep: Report "RHV Page")
    begin
        if Log.NextCall() > 1 then begin
            Log.Add('H2');
            exit;
        end;
        Log.Add('H');
        Steps(Rep);
    end;

    local procedure Steps(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
        Plan: Text;
        I: Integer;
    begin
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
                'B':
                    begin
                        asserterror Rep.SetTableView(Other);
                        Log.Add('bad ' + GetLastErrorText());
                    end;
                'F':
                    begin
                        Rep.UseRequestPage(false);
                        Log.Add('off');
                    end;
                'T':
                    begin
                        Rep.UseRequestPage(true);
                        Log.Add('on');
                    end;
                'G':
                    Log.Add('flag ' + Format(Rep.UseRequestPage(), 0, 9));
                'P':
                    Log.Add('proc ' + Rep.ViewNow());
                'O':
                    Log.Add('id ' + Rep.ObjectId(false));
                'R':
                    begin
                        Rep.RunModal();
                        Log.Add('ran');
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

codeunit 95343 "RHV Direct Use Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    [Test]
    procedure Direct_Log_FS()
    var
        Rep: Report "RHV Page";
    begin
        Start();
        Log.SetPlan('FS');
        Log.SetInitDoes('Log');
        Steps(Rep);
        Assert.AreEqual('init [];rp.init [];off;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    procedure Direct_Log_VSCVS()
    var
        Rep: Report "RHV Page";
    begin
        Start();
        Log.SetPlan('VSCVS');
        Log.SetInitDoes('Log');
        Steps(Rep);
        Assert.AreEqual('init [];rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;clear;init [];rp.init [];view;pre [Id: 1];predata Row [Id: 1] Id true 1;row 1;post;saved;', Log.Take(), 'what ran');
    end;

    local procedure Steps(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Other: Record "RHV Other";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
        Plan: Text;
        I: Integer;
    begin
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
                'B':
                    begin
                        asserterror Rep.SetTableView(Other);
                        Log.Add('bad ' + GetLastErrorText());
                    end;
                'F':
                    begin
                        Rep.UseRequestPage(false);
                        Log.Add('off');
                    end;
                'T':
                    begin
                        Rep.UseRequestPage(true);
                        Log.Add('on');
                    end;
                'G':
                    Log.Add('flag ' + Format(Rep.UseRequestPage(), 0, 9));
                'P':
                    Log.Add('proc ' + Rep.ViewNow());
                'O':
                    Log.Add('id ' + Rep.ObjectId(false));
                'R':
                    begin
                        Rep.RunModal();
                        Log.Add('ran');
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
