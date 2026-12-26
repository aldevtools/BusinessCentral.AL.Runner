// Review round 2: nested runs and the order of SaveAs, Clear and SetTableView in a [ReportHandler].
// Every expected text is the log BC 28.5 wrote for that cell.
codeunit 95335 "RHV Order Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    [Test]
    [HandlerFunctions('InnerOffOnce')]
    procedure Nested_Window_Off_Once()
    begin
        Start();
        Report.RunModal(Report::"RHV Page", true, false);
        Assert.AreEqual('init;rp.init;H1;H2;ran1;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InnerOffTwice')]
    procedure Nested_Window_Off_Twice()
    begin
        Start();
        Report.RunModal(Report::"RHV Page", true, false);
        Assert.AreEqual('init;rp.init;H1;H2;H3;ran2;ran1;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InnerOnOnce')]
    procedure Nested_Window_On_Once()
    begin
        Start();
        Report.RunModal(Report::"RHV Page", true, false);
        Assert.AreEqual('init;rp.init;H1;H2;ran1;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InnerOnTwice')]
    procedure Nested_Window_On_Twice()
    begin
        Start();
        Report.RunModal(Report::"RHV Page", true, false);
        Assert.AreEqual('init;rp.init;H1;H2;H3;ran2;ran1;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InnerLeftOnce')]
    procedure Nested_Window_Left_Once()
    begin
        Start();
        Report.RunModal(Report::"RHV Page", true, false);
        Assert.AreEqual('init;rp.init;H1;H2;ran1;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InnerLeftTwice')]
    procedure Nested_Window_Left_Twice()
    begin
        Start();
        Report.RunModal(Report::"RHV Page", true, false);
        Assert.AreEqual('init;rp.init;H1;H2;H3;ran2;ran1;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InnerOnOnce')]
    procedure Nested_NoWindow_On_Once()
    begin
        Start();
        Report.RunModal(Report::"RHV Page", false, false);
        Assert.AreEqual('init;rp.init;H1;H2;ran1;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InnerOnTwice')]
    procedure Nested_NoWindow_On_Twice()
    begin
        Start();
        Report.RunModal(Report::"RHV Page", false, false);
        Assert.AreEqual('init;rp.init;H1;H2;H3;ran2;ran1;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InnerLeftOnce')]
    procedure Nested_NoWindow_Left_Once()
    begin
        Start();
        Report.RunModal(Report::"RHV Page", false, false);
        Assert.AreEqual('init;rp.init;H1;H2;ran1;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InnerLeftTwice')]
    procedure Nested_NoWindow_Left_Twice()
    begin
        Start();
        Report.RunModal(Report::"RHV Page", false, false);
        Assert.AreEqual('init;rp.init;H1;H2;H3;ran2;ran1;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_S()
    begin
        RunSteps('S', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_SS()
    begin
        RunSteps('SS', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_CS()
    begin
        RunSteps('CS', true, 'init;rp.init;H;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_VS()
    begin
        RunSteps('VS', true, 'init;rp.init;H;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_SSS()
    begin
        RunSteps('SSS', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_SCS()
    begin
        RunSteps('SCS', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_SVS()
    begin
        RunSteps('SVS', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;view;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_CSS()
    begin
        RunSteps('CSS', true, 'init;rp.init;H;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_CCS()
    begin
        RunSteps('CCS', true, 'init;rp.init;H;clear;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_CVS()
    begin
        RunSteps('CVS', true, 'init;rp.init;H;clear;init;rp.init;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_VSS()
    begin
        RunSteps('VSS', true, 'init;rp.init;H;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_VCS()
    begin
        RunSteps('VCS', true, 'init;rp.init;H;view;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_VVS()
    begin
        RunSteps('VVS', true, 'init;rp.init;H;view;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_SSSS()
    begin
        RunSteps('SSSS', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;The object has been run. Use the function CLEAR(Report).;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_SSCS()
    begin
        RunSteps('SSCS', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_SSVS()
    begin
        RunSteps('SSVS', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;view;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_SCSS()
    begin
        RunSteps('SCSS', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_SCCS()
    begin
        RunSteps('SCCS', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_SCVS()
    begin
        RunSteps('SCVS', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;init;rp.init;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_SVSS()
    begin
        RunSteps('SVSS', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;view;The object has been run. Use the function CLEAR(Report).;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_SVCS()
    begin
        RunSteps('SVCS', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;view;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_SVVS()
    begin
        RunSteps('SVVS', true, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;view;view;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_CSSS()
    begin
        RunSteps('CSSS', true, 'init;rp.init;H;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_CSCS()
    begin
        RunSteps('CSCS', true, 'init;rp.init;H;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_CSVS()
    begin
        RunSteps('CSVS', true, 'init;rp.init;H;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;view;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_CCSS()
    begin
        RunSteps('CCSS', true, 'init;rp.init;H;clear;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_CCCS()
    begin
        RunSteps('CCCS', true, 'init;rp.init;H;clear;clear;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_CCVS()
    begin
        RunSteps('CCVS', true, 'init;rp.init;H;clear;clear;init;rp.init;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_CVSS()
    begin
        RunSteps('CVSS', true, 'init;rp.init;H;clear;init;rp.init;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_CVCS()
    begin
        RunSteps('CVCS', true, 'init;rp.init;H;clear;init;rp.init;view;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_CVVS()
    begin
        RunSteps('CVVS', true, 'init;rp.init;H;clear;init;rp.init;view;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_VSSS()
    begin
        RunSteps('VSSS', true, 'init;rp.init;H;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_VSCS()
    begin
        RunSteps('VSCS', true, 'init;rp.init;H;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_VSVS()
    begin
        RunSteps('VSVS', true, 'init;rp.init;H;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;view;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_VCSS()
    begin
        RunSteps('VCSS', true, 'init;rp.init;H;view;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_VCCS()
    begin
        RunSteps('VCCS', true, 'init;rp.init;H;view;clear;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_VCVS()
    begin
        RunSteps('VCVS', true, 'init;rp.init;H;view;clear;init;rp.init;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_VVSS()
    begin
        RunSteps('VVSS', true, 'init;rp.init;H;view;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_VVCS()
    begin
        RunSteps('VVCS', true, 'init;rp.init;H;view;view;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_Window_VVVS()
    begin
        RunSteps('VVVS', true, 'init;rp.init;H;view;view;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_CS()
    begin
        RunSteps('CS', false, 'init;rp.init;H;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_VS()
    begin
        RunSteps('VS', false, 'init;rp.init;H;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_SCS()
    begin
        RunSteps('SCS', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_CSS()
    begin
        RunSteps('CSS', false, 'init;rp.init;H;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_CCS()
    begin
        RunSteps('CCS', false, 'init;rp.init;H;clear;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_CVS()
    begin
        RunSteps('CVS', false, 'init;rp.init;H;clear;init;rp.init;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_VSS()
    begin
        RunSteps('VSS', false, 'init;rp.init;H;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_VCS()
    begin
        RunSteps('VCS', false, 'init;rp.init;H;view;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_VVS()
    begin
        RunSteps('VVS', false, 'init;rp.init;H;view;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_SSCS()
    begin
        RunSteps('SSCS', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_SCSS()
    begin
        RunSteps('SCSS', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_SCCS()
    begin
        RunSteps('SCCS', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_SCVS()
    begin
        RunSteps('SCVS', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;init;rp.init;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_SVCS()
    begin
        RunSteps('SVCS', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;view;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_CSSS()
    begin
        RunSteps('CSSS', false, 'init;rp.init;H;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_CSCS()
    begin
        RunSteps('CSCS', false, 'init;rp.init;H;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_CSVS()
    begin
        RunSteps('CSVS', false, 'init;rp.init;H;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;view;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_CCSS()
    begin
        RunSteps('CCSS', false, 'init;rp.init;H;clear;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_CCCS()
    begin
        RunSteps('CCCS', false, 'init;rp.init;H;clear;clear;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_CCVS()
    begin
        RunSteps('CCVS', false, 'init;rp.init;H;clear;clear;init;rp.init;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_CVSS()
    begin
        RunSteps('CVSS', false, 'init;rp.init;H;clear;init;rp.init;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_CVCS()
    begin
        RunSteps('CVCS', false, 'init;rp.init;H;clear;init;rp.init;view;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_CVVS()
    begin
        RunSteps('CVVS', false, 'init;rp.init;H;clear;init;rp.init;view;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_VSSS()
    begin
        RunSteps('VSSS', false, 'init;rp.init;H;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_VSCS()
    begin
        RunSteps('VSCS', false, 'init;rp.init;H;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_VSVS()
    begin
        RunSteps('VSVS', false, 'init;rp.init;H;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;view;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_VCSS()
    begin
        RunSteps('VCSS', false, 'init;rp.init;H;view;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_VCCS()
    begin
        RunSteps('VCCS', false, 'init;rp.init;H;view;clear;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_VCVS()
    begin
        RunSteps('VCVS', false, 'init;rp.init;H;view;clear;init;rp.init;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_VVSS()
    begin
        RunSteps('VVSS', false, 'init;rp.init;H;view;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_VVCS()
    begin
        RunSteps('VVCS', false, 'init;rp.init;H;view;view;clear;init;rp.init;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_VVVS()
    begin
        RunSteps('VVVS', false, 'init;rp.init;H;view;view;view;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [ReportHandler]
    procedure InnerLeftOnce(var Rep: Report "RHV Page")
    var
        N: Integer;
    begin
        N := Log.NextCall();
        Log.Add('H' + Format(N));
        if N > 1 then
            exit;
        Rep.RunModal();
        Log.Add('ran' + Format(N));
    end;

    [ReportHandler]
    procedure InnerLeftTwice(var Rep: Report "RHV Page")
    var
        N: Integer;
    begin
        N := Log.NextCall();
        Log.Add('H' + Format(N));
        if N > 2 then
            exit;
        Rep.RunModal();
        Log.Add('ran' + Format(N));
    end;

    [ReportHandler]
    procedure InnerOffOnce(var Rep: Report "RHV Page")
    var
        N: Integer;
    begin
        N := Log.NextCall();
        Log.Add('H' + Format(N));
        if N > 1 then
            exit;
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran' + Format(N));
    end;

    [ReportHandler]
    procedure InnerOffTwice(var Rep: Report "RHV Page")
    var
        N: Integer;
    begin
        N := Log.NextCall();
        Log.Add('H' + Format(N));
        if N > 2 then
            exit;
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran' + Format(N));
    end;

    [ReportHandler]
    procedure InnerOnOnce(var Rep: Report "RHV Page")
    var
        N: Integer;
    begin
        N := Log.NextCall();
        Log.Add('H' + Format(N));
        if N > 1 then
            exit;
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Log.Add('ran' + Format(N));
    end;

    [ReportHandler]
    procedure InnerOnTwice(var Rep: Report "RHV Page")
    var
        N: Integer;
    begin
        N := Log.NextCall();
        Log.Add('H' + Format(N));
        if N > 2 then
            exit;
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Log.Add('ran' + Format(N));
    end;

    [ReportHandler]
    procedure StepsHandler(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
        Steps: Text;
        I: Integer;
        Saved: Boolean;
    begin
        Log.Add('H');
        Steps := Log.GetPlan();
        Row.SetRange(Id, 1);
        Target.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Steps) do
            case Steps[I] of
                'S':
                    begin
                        if Saved then begin
                            if Rep.SaveAs('', ReportFormat::Xml, OutStr) then
                                Log.Add('again')
                            else
                                Log.Add(GetLastErrorText());
                        end else begin
                            Rep.SaveAs('', ReportFormat::Xml, OutStr);
                            Log.Add('saved');
                        end;
                        Saved := true;
                    end;
                'C':
                    begin
                        Clear(Rep);
                        Log.Add('clear');
                        Saved := false;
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
    local procedure RunSteps(Steps: Text; ReqWindow: Boolean; Expected: Text)
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan(Steps);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", ReqWindow, false, Row);
        Assert.AreEqual(Expected, Log.Take(), 'what ran');
    end;
}

codeunit 95336 "RHV Kept Order Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    [Test]
    [HandlerFunctions('InnerOffOnce')]
    procedure Nested_NoWindow_Off_Once()
    begin
        Start();
        Report.RunModal(Report::"RHV Page", false, false);
        Assert.AreEqual('init;rp.init;H1;H2;ran1;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('InnerOffTwice')]
    procedure Nested_NoWindow_Off_Twice()
    begin
        Start();
        Report.RunModal(Report::"RHV Page", false, false);
        Assert.AreEqual('init;rp.init;H1;H2;H3;ran2;ran1;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_S()
    begin
        RunSteps('S', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_SS()
    begin
        RunSteps('SS', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_SSS()
    begin
        RunSteps('SSS', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_SVS()
    begin
        RunSteps('SVS', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;view;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_SSSS()
    begin
        RunSteps('SSSS', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;The object has been run. Use the function CLEAR(Report).;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_SSVS()
    begin
        RunSteps('SSVS', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;The object has been run. Use the function CLEAR(Report).;view;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_SVSS()
    begin
        RunSteps('SVSS', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;view;The object has been run. Use the function CLEAR(Report).;The object has been run. Use the function CLEAR(Report).;');
    end;

    [Test]
    [HandlerFunctions('StepsHandler')]
    procedure Order_NoWindow_SVVS()
    begin
        RunSteps('SVVS', false, 'init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 2;row 2;row 3;post;saved;view;view;The object has been run. Use the function CLEAR(Report).;');
    end;

    [ReportHandler]
    procedure InnerOffOnce(var Rep: Report "RHV Page")
    var
        N: Integer;
    begin
        N := Log.NextCall();
        Log.Add('H' + Format(N));
        if N > 1 then
            exit;
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran' + Format(N));
    end;

    [ReportHandler]
    procedure InnerOffTwice(var Rep: Report "RHV Page")
    var
        N: Integer;
    begin
        N := Log.NextCall();
        Log.Add('H' + Format(N));
        if N > 2 then
            exit;
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran' + Format(N));
    end;

    [ReportHandler]
    procedure StepsHandler(var Rep: Report "RHV Page")
    var
        Row: Record "RHV Row";
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
        Steps: Text;
        I: Integer;
        Saved: Boolean;
    begin
        Log.Add('H');
        Steps := Log.GetPlan();
        Row.SetRange(Id, 1);
        Target.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Steps) do
            case Steps[I] of
                'S':
                    begin
                        if Saved then begin
                            if Rep.SaveAs('', ReportFormat::Xml, OutStr) then
                                Log.Add('again')
                            else
                                Log.Add(GetLastErrorText());
                        end else begin
                            Rep.SaveAs('', ReportFormat::Xml, OutStr);
                            Log.Add('saved');
                        end;
                        Saved := true;
                    end;
                'C':
                    begin
                        Clear(Rep);
                        Log.Add('clear');
                        Saved := false;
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
    local procedure RunSteps(Steps: Text; ReqWindow: Boolean; Expected: Text)
    var
        Row: Record "RHV Row";
    begin
        Start();
        Log.SetPlan(Steps);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", ReqWindow, false, Row);
        Assert.AreEqual(Expected, Log.Take(), 'what ran');
    end;
}

// What stays refused next to the nested run with the page left as it was: the getter in that handler, and a Run there.
codeunit 95337 "RHV Refused Nested Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "RHV Log";

    [Test]
    [HandlerFunctions('GetterHandler')]
    procedure Nested_NoWindow_Getter()
    begin
        Report.RunModal(Report::"RHV Page", false, false);
    end;

    [Test]
    [HandlerFunctions('PlainRunHandler')]
    procedure Nested_NoWindow_Left_Run()
    begin
        Report.RunModal(Report::"RHV Page", false, false);
    end;

    [ReportHandler]
    procedure GetterHandler(var Rep: Report "RHV Page")
    begin
        Log.Add(Format(Rep.UseRequestPage()));
    end;

    [ReportHandler]
    procedure PlainRunHandler(var Rep: Report "RHV Page")
    begin
        if Log.NextCall() > 1 then
            exit;
        Rep.Run();
    end;
}
