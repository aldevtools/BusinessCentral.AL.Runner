// Review round 1, H3 and H4: extension controls on a base variable that no base control shows, and the trigger order of
// several extensions. Each report has a base control on BaseVal only.

// Two extensions, each a control on Shared (Text), one on SharedDec (Decimal); the higher id is declared first.
report 71132 "NRX Shared"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } } }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
        SharedDec: Decimal;
    var
        L: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Shared + ' dec=' + Format(SharedDec));
    end;
}

reportextension 71134 "NRX Shared Hi" extends "NRX Shared"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

reportextension 71133 "NRX Shared Lo" extends "NRX Shared"
{
    requestpage
    {
        layout
        {
            addlast(G)
            {
                field(LoCtl; Shared) { ApplicationArea = All; }
                field(LoCtl2; Shared) { ApplicationArea = All; }
                field(DecCtl; SharedDec) { ApplicationArea = All; }
            }
        }
    }
    trigger OnPreReport()
    begin
    end;
}

// SaveValues = true base page with an extension control on a base variable no base control shows.
report 71135 "NRX SharedSaved"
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
}

reportextension 71136 "NRX SharedSaved Ext" extends "NRX SharedSaved"
{
    requestpage { layout { addlast(G) { field(ExtCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

// Three extensions declared out of id order, each with OnOpenPage and OnBeforeValidate and OnAfterValidate on the base field.
report 71137 "NRX Order3"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage
    {
        layout
        {
            area(Content)
            {
                group(G)
                {
                    field(BaseCtl; BaseVal)
                    {
                        ApplicationArea = All;
                        trigger OnValidate()
                        begin
                            L.Add('base validate');
                        end;
                    }
                }
            }
        }
        trigger OnOpenPage()
        begin
            L.Add('base open');
        end;
    }
    var
        BaseVal: Integer;
        L: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        L.Add('base pre');
    end;
}

reportextension 71139 "NRX Order3 C" extends "NRX Order3"
{
    requestpage
    {
        layout
        {
            modify(BaseCtl)
            {
                trigger OnBeforeValidate()
                begin
                    L.Add('71139 before');
                end;

                trigger OnAfterValidate()
                begin
                    L.Add('71139 after');
                end;
            }
        }
        trigger OnOpenPage()
        begin
            L.Add('71139 open');
        end;
    }
    var
        L: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        L.Add('71139 pre');
    end;
}

reportextension 71138 "NRX Order3 B" extends "NRX Order3"
{
    requestpage
    {
        layout
        {
            modify(BaseCtl)
            {
                trigger OnBeforeValidate()
                begin
                    L.Add('71138 before');
                end;

                trigger OnAfterValidate()
                begin
                    L.Add('71138 after');
                end;
            }
        }
        trigger OnOpenPage()
        begin
            L.Add('71138 open');
        end;
    }
    var
        L: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        L.Add('71138 pre');
    end;
}

reportextension 71140 "NRX Order3 A" extends "NRX Order3"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
            L.Add('71140 open');
        end;
    }
    var
        L: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        L.Add('71140 pre');
    end;
}

codeunit 71153 "NRX Mirror Order Neighbors"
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
    [HandlerFunctions('SharedHandler')]
    procedure Shared_SetHigherIdControl_Dead()
    begin
        L.Take();
        Step := 1;
        Report.Run(Report::"NRX Shared");
        Check('hi=[] lo=[];pre shared= dec=0;', L.Take());
    end;

    [Test]
    [HandlerFunctions('SharedHandler')]
    procedure Shared_SetLowerIdControl_Written()
    begin
        L.Take();
        Step := 2;
        Report.Run(Report::"NRX Shared");
        Check('hi=[lo] lo=[lo];pre shared=lo dec=0;', L.Take());
    end;

    [Test]
    [HandlerFunctions('SharedHandler')]
    procedure Shared_DecimalWritten()
    begin
        L.Take();
        Step := 3;
        Report.Run(Report::"NRX Shared");
        Check('pre shared= dec=12.5;', L.Take());
    end;

    [Test]
    [HandlerFunctions('SharedHandler')]
    procedure Shared_RunRequestPage_TwoControlsListedOnce()
    begin
        L.Take();
        Step := 4;
        Check('<Field name="BaseVal">0</Field><Field name="Shared">two</Field><Field name="SharedDec">0</Field>',
            Options(Report.RunRequestPage(Report::"NRX Shared")));
    end;

    [Test]
    [HandlerFunctions('SharedHandler')]
    procedure Shared_SeededByDeadControlName_SetsNothing()
    begin
        L.Take();
        Step := 5;
        Report.RunRequestPage(Report::"NRX Shared",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NRX Shared" id="71132"><Options><Field name="HiCtl">seed</Field></Options></ReportParameters>');
        Check('hi=[] lo=[];', L.Take());
    end;

    [Test]
    [HandlerFunctions('Order3Handler')]
    procedure Order3_IdOrder_BeforeBaseAfter()
    begin
        L.Take();
        Report.Run(Report::"NRX Order3");
        Check('base open;71138 open;71139 open;71140 open;71138 before;71139 before;base validate;71138 after;71139 after;base pre;71138 pre;71139 pre;71140 pre;', L.Take());
    end;

    [RequestPageHandler]
    procedure SharedHandler(var RP: TestRequestPage "NRX Shared")
    begin
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue('hi');
                    L.Add('hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                end;
            2:
                begin
                    RP.LoCtl.SetValue('lo');
                    L.Add('hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                end;
            3:
                begin
                    RP.DecCtl.SetValue(12.5);
                end;
            4:
                begin
                    RP.LoCtl.SetValue('one');
                    RP.LoCtl2.SetValue('two');
                end;
            5:
                L.Add('hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        end;
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure Order3Handler(var RP: TestRequestPage "NRX Order3")
    begin
        RP.BaseCtl.SetValue(5);
        RP.OK().Invoke();
    end;
}

// A Time variable (no type the probe measured): the extension control keeps main's drop, and the parameters text keeps main's
// refusal.
report 71141 "NRX SharedTime"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } } }
    protected var
        BaseVal: Integer;
        SharedTime: Time;
    var
        L: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        L.Add('pre time=' + Format(SharedTime));
    end;
}

reportextension 71142 "NRX SharedTime Ext" extends "NRX SharedTime"
{
    requestpage { layout { addlast(G) { field(TimeCtl; SharedTime) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

// Refused shapes, in a codeunit of their own so that no other test runs after a refused one.
codeunit 71154 "NRX Mirror Refused Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "NRX Log";

    [Test]
    [HandlerFunctions('TimeHandler')]
    procedure SharedTime_Run_Dropped()
    begin
        L.Take();
        Report.Run(Report::"NRX SharedTime");
        if L.Take() <> 'pre time=;' then
            Error('the time was written');
    end;

    [Test]
    [HandlerFunctions('TimeHandler')]
    procedure SharedTime_RunRequestPage_Refused()
    begin
        Report.RunRequestPage(Report::"NRX SharedTime");
    end;

    [Test]
    [HandlerFunctions('SavedHandler')]
    procedure SharedSaved_OkClose_Refused()
    begin
        Report.Run(Report::"NRX SharedSaved");
    end;

    [RequestPageHandler]
    procedure TimeHandler(var RP: TestRequestPage "NRX SharedTime")
    begin
        RP.TimeCtl.SetValue(100000T);
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure SavedHandler(var RP: TestRequestPage "NRX SharedSaved")
    begin
        RP.ExtCtl.SetValue('kept');
        RP.OK().Invoke();
    end;
}
