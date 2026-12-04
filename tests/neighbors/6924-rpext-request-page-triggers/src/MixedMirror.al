// Review round 2, H1: two extensions with a control each on a base variable that no base control shows, where one or both
// extensions only add a request page (do not change the run). Each report has a base control on BaseVal only.

// A: the lower id has a request page only, the higher id changes the run.
report 71193 "NRX MixA"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } } }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 71194 "NRX MixA Lo" extends "NRX MixA"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 71195 "NRX MixA Hi" extends "NRX MixA"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

// B: the lower id changes the run, the higher id has a request page only.
report 71196 "NRX MixB"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } } }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 71197 "NRX MixB Lo" extends "NRX MixB"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

reportextension 71198 "NRX MixB Hi" extends "NRX MixB"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

// C: both have a request page only.
report 71199 "NRX MixC"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } } }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 71200 "NRX MixC Lo" extends "NRX MixC"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 71201 "NRX MixC Hi" extends "NRX MixC"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

// A with a Time variable (a type no probe measured): main's answer, the run-changing control drops, the other writes.
report 71202 "NRX MixTime"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } } }
    protected var
        BaseVal: Integer;
        Shared: Time;
    var
        L: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 71203 "NRX MixTime Lo" extends "NRX MixTime"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 71204 "NRX MixTime Hi" extends "NRX MixTime"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

// One extension that does not change the run, a Boolean control on a base variable no base control shows: main's answer.
report 71207 "NRX MixSolo"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } } }
    protected var
        BaseVal: Integer;
        Shared: Boolean;
    var
        L: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 71208 "NRX MixSolo Ext" extends "NRX MixSolo"
{
    requestpage { layout { addlast(G) { field(SoloCtl; Shared) { ApplicationArea = All; } } } }
}

codeunit 71205 "NRX Mixed Mirror Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "NRX Log";
        Step: Integer;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    local procedure Options(Parameters: Text): Text
    begin
        exit(Parameters.Substring(Parameters.IndexOf('<Options>') + 9, Parameters.IndexOf('</Options>') - Parameters.IndexOf('<Options>') - 9));
    end;

    [Test]
    [HandlerFunctions('MixAHandler')]
    procedure MixA_SetHiCtl_Dead()
    begin
        L.Take();
        Step := 1;
        Report.Run(Report::"NRX MixA");
        Check('hi=[] lo=[];pre shared=;', L.Take());
    end;

    [Test]
    [HandlerFunctions('MixAHandler')]
    procedure MixA_SetLoCtl_Written()
    begin
        L.Take();
        Step := 2;
        Report.Run(Report::"NRX MixA");
        Check('hi=[lo] lo=[lo];pre shared=lo;', L.Take());
    end;

    [Test]
    [HandlerFunctions('MixAHandler')]
    procedure MixA_RunRequestPage_SetHiCtl_ListedEmpty()
    begin
        L.Take();
        Step := 1;
        Check('<Field name="BaseVal">0</Field><Field name="Shared" />', Options(Report.RunRequestPage(Report::"NRX MixA")));
    end;

    [Test]
    [HandlerFunctions('MixAHandler')]
    procedure MixA_SeededByLoCtlName_SetsNothing()
    begin
        L.Take();
        Step := 0;
        Report.RunRequestPage(Report::"NRX MixA",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NRX MixA" id="71193"><Options><Field name="LoCtl">seed</Field></Options></ReportParameters>');
        Check('hi=[] lo=[];', L.Take());
    end;

    [Test]
    [HandlerFunctions('MixAHandler')]
    procedure MixA_SeededByHiCtlName_SetsNothing()
    begin
        L.Take();
        Step := 0;
        Report.RunRequestPage(Report::"NRX MixA",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NRX MixA" id="71193"><Options><Field name="HiCtl">seed</Field></Options></ReportParameters>');
        Check('hi=[] lo=[];', L.Take());
    end;

    [Test]
    [HandlerFunctions('MixBHandler')]
    procedure MixB_SetHiCtl_Dead()
    begin
        L.Take();
        Step := 1;
        Report.Run(Report::"NRX MixB");
        Check('hi=[] lo=[];pre shared=;', L.Take());
    end;

    [Test]
    [HandlerFunctions('MixBHandler')]
    procedure MixB_SetLoCtl_Written()
    begin
        L.Take();
        Step := 2;
        Report.Run(Report::"NRX MixB");
        Check('hi=[lo] lo=[lo];pre shared=lo;', L.Take());
    end;

    [Test]
    [HandlerFunctions('MixBHandler')]
    procedure MixB_RunRequestPage_SetHiCtl_ListedEmpty()
    begin
        L.Take();
        Step := 1;
        Check('<Field name="BaseVal">0</Field><Field name="Shared" />', Options(Report.RunRequestPage(Report::"NRX MixB")));
    end;

    [Test]
    [HandlerFunctions('MixBHandler')]
    procedure MixB_SeededByLoCtlName_SetsNothing()
    begin
        L.Take();
        Step := 0;
        Report.RunRequestPage(Report::"NRX MixB",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NRX MixB" id="71196"><Options><Field name="LoCtl">seed</Field></Options></ReportParameters>');
        Check('hi=[] lo=[];', L.Take());
    end;

    [Test]
    [HandlerFunctions('MixBHandler')]
    procedure MixB_SeededByHiCtlName_SetsNothing()
    begin
        L.Take();
        Step := 0;
        Report.RunRequestPage(Report::"NRX MixB",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NRX MixB" id="71196"><Options><Field name="HiCtl">seed</Field></Options></ReportParameters>');
        Check('hi=[] lo=[];', L.Take());
    end;

    [Test]
    [HandlerFunctions('MixCHandler')]
    procedure MixC_SetHiCtl_Dead()
    begin
        L.Take();
        Step := 1;
        Report.Run(Report::"NRX MixC");
        Check('hi=[] lo=[];pre shared=;', L.Take());
    end;

    [Test]
    [HandlerFunctions('MixCHandler')]
    procedure MixC_SetLoCtl_Written()
    begin
        L.Take();
        Step := 2;
        Report.Run(Report::"NRX MixC");
        Check('hi=[lo] lo=[lo];pre shared=lo;', L.Take());
    end;

    [Test]
    [HandlerFunctions('MixCHandler')]
    procedure MixC_RunRequestPage_SetHiCtl_ListedEmpty()
    begin
        L.Take();
        Step := 1;
        Check('<Field name="BaseVal">0</Field><Field name="Shared" />', Options(Report.RunRequestPage(Report::"NRX MixC")));
    end;

    [Test]
    [HandlerFunctions('MixCHandler')]
    procedure MixC_SeededByLoCtlName_SetsNothing()
    begin
        L.Take();
        Step := 0;
        Report.RunRequestPage(Report::"NRX MixC",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NRX MixC" id="71199"><Options><Field name="LoCtl">seed</Field></Options></ReportParameters>');
        Check('hi=[] lo=[];', L.Take());
    end;

    [Test]
    [HandlerFunctions('MixCHandler')]
    procedure MixC_SeededByHiCtlName_SetsNothing()
    begin
        L.Take();
        Step := 0;
        Report.RunRequestPage(Report::"NRX MixC",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NRX MixC" id="71199"><Options><Field name="HiCtl">seed</Field></Options></ReportParameters>');
        Check('hi=[] lo=[];', L.Take());
    end;
    [RequestPageHandler]
    procedure MixAHandler(var RP: TestRequestPage "NRX MixA")
    begin
        case Step of
            1:
                RP.HiCtl.SetValue('hi');
            2:
                RP.LoCtl.SetValue('lo');
        end;
        L.Add('hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure MixBHandler(var RP: TestRequestPage "NRX MixB")
    begin
        case Step of
            1:
                RP.HiCtl.SetValue('hi');
            2:
                RP.LoCtl.SetValue('lo');
        end;
        L.Add('hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure MixCHandler(var RP: TestRequestPage "NRX MixC")
    begin
        case Step of
            1:
                RP.HiCtl.SetValue('hi');
            2:
                RP.LoCtl.SetValue('lo');
        end;
        L.Add('hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        RP.OK().Invoke();
    end;
}

// Shapes that keep main's answer, in their own codeunit: on main the mixed shapes above refuse, and a test run after a
// refusal is flagged.
codeunit 71206 "NRX Mixed Kept Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "NRX Log";
        Step: Integer;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    [Test]
    [HandlerFunctions('MixTimeHandler')]
    procedure MixTime_SetHiCtl_Dropped()
    begin
        L.Take();
        Step := 3;
        Report.Run(Report::"NRX MixTime");
        Check('pre shared=;', L.Take());
    end;

    [Test]
    [HandlerFunctions('MixTimeHandler')]
    procedure MixTime_SetLoCtl_Written()
    begin
        L.Take();
        Step := 4;
        Report.Run(Report::"NRX MixTime");
        Check('pre shared=10:00:00 AM;', L.Take());
    end;

    [RequestPageHandler]
    procedure MixTimeHandler(var RP: TestRequestPage "NRX MixTime")
    begin
        case Step of
            3:
                RP.HiCtl.SetValue(100000T);
            4:
                RP.LoCtl.SetValue(100000T);
        end;
        RP.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('MixSoloHandler')]
    procedure MixSolo_PlainOnlyExtension_WritesAsOnMain()
    begin
        L.Take();
        Report.Run(Report::"NRX MixSolo");
        Check('pre shared=Yes;', L.Take());
    end;

    [RequestPageHandler]
    procedure MixSoloHandler(var RP: TestRequestPage "NRX MixSolo")
    begin
        RP.SoloCtl.SetValue(true);
        RP.OK().Invoke();
    end;
}
