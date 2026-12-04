// Review round 3, H1: a control named like its variable (`field(Shared; Shared)`), the lower-id or the higher-id one, on a
// base variable that no base control shows; the parameters text names the variable. No probe cell measures this shape yet:
// main's answer (the variable is set, both controls show it). H2: a SaveValues request page in shapes A and C, closed by OK:
// the lower-id value is stored (corpus PR 1937 ReportExtRequestPageMixedMirrorMore.al SA :1755, SC :1885).

// A, the lower-id control named like the variable.
report 71210 "NRX NamedALo"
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

reportextension 71211 "NRX NamedALo L" extends "NRX NamedALo"
{
    requestpage { layout { addlast(G) { field(Shared; Shared) { ApplicationArea = All; } } } }
}

reportextension 71212 "NRX NamedALo H" extends "NRX NamedALo"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

// A, the higher-id control named like the variable.
report 71213 "NRX NamedAHi"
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

reportextension 71214 "NRX NamedAHi L" extends "NRX NamedAHi"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 71215 "NRX NamedAHi H" extends "NRX NamedAHi"
{
    requestpage { layout { addlast(G) { field(Shared; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

// B, the lower-id control named like the variable.
report 71216 "NRX NamedBLo"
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

reportextension 71217 "NRX NamedBLo L" extends "NRX NamedBLo"
{
    requestpage { layout { addlast(G) { field(Shared; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

reportextension 71218 "NRX NamedBLo H" extends "NRX NamedBLo"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

// B, the higher-id control named like the variable.
report 71219 "NRX NamedBHi"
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

reportextension 71220 "NRX NamedBHi L" extends "NRX NamedBHi"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

reportextension 71221 "NRX NamedBHi H" extends "NRX NamedBHi"
{
    requestpage { layout { addlast(G) { field(Shared; Shared) { ApplicationArea = All; } } } }
}

// C, the lower-id control named like the variable.
report 71222 "NRX NamedCLo"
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

reportextension 71223 "NRX NamedCLo L" extends "NRX NamedCLo"
{
    requestpage { layout { addlast(G) { field(Shared; Shared) { ApplicationArea = All; } } } }
}

reportextension 71224 "NRX NamedCLo H" extends "NRX NamedCLo"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

// C, the higher-id control named like the variable.
report 71225 "NRX NamedCHi"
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

reportextension 71226 "NRX NamedCHi L" extends "NRX NamedCHi"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 71227 "NRX NamedCHi H" extends "NRX NamedCHi"
{
    requestpage { layout { addlast(G) { field(Shared; Shared) { ApplicationArea = All; } } } }
}

// A on a SaveValues request page.
report 71228 "NRX SavedA"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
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

reportextension 71229 "NRX SavedA L" extends "NRX SavedA"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 71230 "NRX SavedA H" extends "NRX SavedA"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

// C on a SaveValues request page.
report 71231 "NRX SavedC"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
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

reportextension 71232 "NRX SavedC L" extends "NRX SavedC"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 71233 "NRX SavedC H" extends "NRX SavedC"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

codeunit 71234 "NRX Named Like Var Neighbors"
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
    [HandlerFunctions('NamedALoHandler')]
    procedure NamedA_LoCtlNamedLikeVar_SeededByVarName()
    begin
        L.Take();
        Report.RunRequestPage(Report::"NRX NamedALo",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NRX NamedALo" id="71210"><Options><Field name="Shared">seed</Field></Options></ReportParameters>');
        Check('hi=[seed] lo=[seed];', L.Take());
    end;

    [Test]
    [HandlerFunctions('NamedAHiHandler')]
    procedure NamedA_HiCtlNamedLikeVar_SeededByVarName()
    begin
        L.Take();
        Report.RunRequestPage(Report::"NRX NamedAHi",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NRX NamedAHi" id="71213"><Options><Field name="Shared">seed</Field></Options></ReportParameters>');
        Check('hi=[seed] lo=[seed];', L.Take());
    end;

    [Test]
    [HandlerFunctions('NamedBLoHandler')]
    procedure NamedB_LoCtlNamedLikeVar_SeededByVarName()
    begin
        L.Take();
        Report.RunRequestPage(Report::"NRX NamedBLo",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NRX NamedBLo" id="71216"><Options><Field name="Shared">seed</Field></Options></ReportParameters>');
        Check('hi=[seed] lo=[seed];', L.Take());
    end;

    [Test]
    [HandlerFunctions('NamedBHiHandler')]
    procedure NamedB_HiCtlNamedLikeVar_SeededByVarName()
    begin
        L.Take();
        Report.RunRequestPage(Report::"NRX NamedBHi",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NRX NamedBHi" id="71219"><Options><Field name="Shared">seed</Field></Options></ReportParameters>');
        Check('hi=[seed] lo=[seed];', L.Take());
    end;

    [Test]
    [HandlerFunctions('NamedCLoHandler')]
    procedure NamedC_LoCtlNamedLikeVar_SeededByVarName()
    begin
        L.Take();
        Report.RunRequestPage(Report::"NRX NamedCLo",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NRX NamedCLo" id="71222"><Options><Field name="Shared">seed</Field></Options></ReportParameters>');
        Check('hi=[seed] lo=[seed];', L.Take());
    end;

    [Test]
    [HandlerFunctions('NamedCHiHandler')]
    procedure NamedC_HiCtlNamedLikeVar_SeededByVarName()
    begin
        L.Take();
        Report.RunRequestPage(Report::"NRX NamedCHi",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NRX NamedCHi" id="71225"><Options><Field name="Shared">seed</Field></Options></ReportParameters>');
        Check('hi=[seed] lo=[seed];', L.Take());
    end;

    [Test]
    [HandlerFunctions('SavedCHandler')]
    procedure SavedC_OkClose_NextRun()
    begin
        L.Take();
        Step := 1;
        Report.Run(Report::"NRX SavedC");
        Step := 0;
        Report.Run(Report::"NRX SavedC");
        Check('open lo=[];pre shared=kept;open lo=[kept];pre shared=kept;', L.Take());
    end;

    [RequestPageHandler]
    procedure NamedALoHandler(var RP: TestRequestPage "NRX NamedALo")
    begin
        L.Add('hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.Shared.Value() + ']');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure NamedAHiHandler(var RP: TestRequestPage "NRX NamedAHi")
    begin
        L.Add('hi=[' + RP.Shared.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure NamedBLoHandler(var RP: TestRequestPage "NRX NamedBLo")
    begin
        L.Add('hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.Shared.Value() + ']');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure NamedBHiHandler(var RP: TestRequestPage "NRX NamedBHi")
    begin
        L.Add('hi=[' + RP.Shared.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure NamedCLoHandler(var RP: TestRequestPage "NRX NamedCLo")
    begin
        L.Add('hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.Shared.Value() + ']');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure NamedCHiHandler(var RP: TestRequestPage "NRX NamedCHi")
    begin
        L.Add('hi=[' + RP.Shared.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        RP.OK().Invoke();
    end;


    [RequestPageHandler]
    procedure SavedCHandler(var RP: TestRequestPage "NRX SavedC")
    begin
        L.Add('open lo=[' + RP.LoCtl.Value() + ']');
        if Step = 1 then
            RP.LoCtl.SetValue('kept');
        RP.OK().Invoke();
    end;
}

// Main refuses this shape (the OK close of a SaveValues request page that a run-changing extension extends); its own codeunit,
// so the refusal does not taint the tests above.
codeunit 71235 "NRX Named Refused Neighbors"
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
    [HandlerFunctions('SavedAHandler')]
    procedure SavedA_OkClose_NextRun()
    begin
        L.Take();
        Step := 1;
        Report.Run(Report::"NRX SavedA");
        Step := 0;
        Report.Run(Report::"NRX SavedA");
        Check('open lo=[];pre shared=kept;open lo=[kept];pre shared=kept;', L.Take());
    end;

    [RequestPageHandler]
    procedure SavedAHandler(var RP: TestRequestPage "NRX SavedA")
    begin
        L.Add('open lo=[' + RP.LoCtl.Value() + ']');
        if Step = 1 then
            RP.LoCtl.SetValue('kept');
        RP.OK().Invoke();
    end;
}
