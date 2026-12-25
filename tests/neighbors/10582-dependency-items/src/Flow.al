// CurrReport.Break, Skip and Quit in the triggers of a modify of a dependency item.
reportextension 50869 "NB Flow Consumer" extends "NB Flow"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem()
            begin
                Trace.Push('BeforePre');
                if Trace.Mode() = 'Break BeforePre' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip BeforePre' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit BeforePre' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure BeforePre' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnAfterPreDataItem()
            begin
                Trace.Push('AfterPre');
                if Trace.Mode() = 'Break AfterPre' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip AfterPre' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit AfterPre' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure AfterPre' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnBeforeAfterGetRecord()
            begin
                Trace.Push('BeforeAGR');
                if Trace.Mode() = 'Break BeforeAGR' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip BeforeAGR' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit BeforeAGR' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure BeforeAGR' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnAfterAfterGetRecord()
            begin
                Trace.Push('AfterAGR');
                if Trace.Mode() = 'Break AfterAGR' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip AfterAGR' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit AfterAGR' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure AfterAGR' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnBeforePostDataItem()
            begin
                Trace.Push('BeforePost');
                if Trace.Mode() = 'Break BeforePost' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip BeforePost' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit BeforePost' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure BeforePost' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnAfterPostDataItem()
            begin
                Trace.Push('AfterPost');
                if Trace.Mode() = 'Break AfterPost' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip AfterPost' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit AfterPost' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure AfterPost' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;
        }
    }

    var
        Trace: Codeunit "NB Trace";

    local procedure BreakInAProcedure()
    begin
        CurrReport.Break();
    end;
}

reportextension 50870 "NB Flow Child Consumer" extends "NB Flow Child"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem()
            begin
                Trace.Push('BeforePre');
                if Trace.Mode() = 'Break BeforePre' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip BeforePre' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit BeforePre' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure BeforePre' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnAfterPreDataItem()
            begin
                Trace.Push('AfterPre');
                if Trace.Mode() = 'Break AfterPre' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip AfterPre' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit AfterPre' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure AfterPre' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnBeforeAfterGetRecord()
            begin
                Trace.Push('BeforeAGR');
                if Trace.Mode() = 'Break BeforeAGR' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip BeforeAGR' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit BeforeAGR' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure BeforeAGR' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnAfterAfterGetRecord()
            begin
                Trace.Push('AfterAGR');
                if Trace.Mode() = 'Break AfterAGR' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip AfterAGR' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit AfterAGR' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure AfterAGR' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnBeforePostDataItem()
            begin
                Trace.Push('BeforePost');
                if Trace.Mode() = 'Break BeforePost' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip BeforePost' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit BeforePost' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure BeforePost' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnAfterPostDataItem()
            begin
                Trace.Push('AfterPost');
                if Trace.Mode() = 'Break AfterPost' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip AfterPost' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit AfterPost' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure AfterPost' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;
        }
    }

    var
        Trace: Codeunit "NB Trace";

    local procedure BreakInAProcedure()
    begin
        CurrReport.Break();
    end;
}

reportextension 50872 "NB Flow Saved Consumer" extends "NB Flow Saved"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem()
            begin
                Trace.Push('BeforePre');
                if Trace.Mode() = 'Break BeforePre' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip BeforePre' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit BeforePre' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure BeforePre' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnAfterPreDataItem()
            begin
                Trace.Push('AfterPre');
                if Trace.Mode() = 'Break AfterPre' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip AfterPre' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit AfterPre' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure AfterPre' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnBeforeAfterGetRecord()
            begin
                Trace.Push('BeforeAGR');
                if Trace.Mode() = 'Break BeforeAGR' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip BeforeAGR' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit BeforeAGR' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure BeforeAGR' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnAfterAfterGetRecord()
            begin
                Trace.Push('AfterAGR');
                if Trace.Mode() = 'Break AfterAGR' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip AfterAGR' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit AfterAGR' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure AfterAGR' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnBeforePostDataItem()
            begin
                Trace.Push('BeforePost');
                if Trace.Mode() = 'Break BeforePost' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip BeforePost' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit BeforePost' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure BeforePost' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;

            trigger OnAfterPostDataItem()
            begin
                Trace.Push('AfterPost');
                if Trace.Mode() = 'Break AfterPost' then
                    CurrReport.Break();
                if Trace.Mode() = 'Skip AfterPost' then
                    CurrReport.Skip();
                if Trace.Mode() = 'Quit AfterPost' then
                    CurrReport.Quit();
                if Trace.Mode() = 'Procedure AfterPost' then
                    BreakInAProcedure();
                if Trace.Mode() <> '' then
                    Trace.Push('end');
            end;
        }
    }

    var
        Trace: Codeunit "NB Trace";

    local procedure BreakInAProcedure()
    begin
        CurrReport.Break();
    end;
}

reportextension 50871 "NB Inverted Page Consumer" extends "NB Inverted Page"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem() begin Trace.Push('BeforePre'); end;
            trigger OnAfterPreDataItem() begin Trace.Push('AfterPre'); end;
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
            trigger OnAfterAfterGetRecord() begin Trace.Push('AfterAGR'); end;
            trigger OnBeforePostDataItem() begin Trace.Push('BeforePost'); end;
            trigger OnAfterPostDataItem() begin Trace.Push('AfterPost'); end;
        }
    }

    requestpage
    {
        trigger OnOpenPage() begin Trace.Push('Open'); end;
    }

    var
        Trace: Codeunit "NB Trace";
}

codeunit 50870 "NB Flow Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "NB Row";
        Buffer: Record "NB Row" temporary;
        Trace: Codeunit "NB Trace";
        Flow: Report "NB Flow";
        FlowChild: Report "NB Flow Child";
        Out: OutStream;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure RunModal_Break_BeforePre()
    begin
        Start('Break BeforePre');
        Flow.RunModal();
        Same(Trace.Read(), 'BeforePre|own.Pre|AfterPre|end|BeforePost|end|own.Post|AfterPost|end');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure RunModal_Break_AfterPre()
    begin
        Start('Break AfterPre');
        Flow.RunModal();
        Same(Trace.Read(), 'BeforePre|end|own.Pre|AfterPre|BeforePost|end|own.Post|AfterPost|end');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure RunModal_Skip_BeforeAGR()
    begin
        Start('Skip BeforeAGR');
        Flow.RunModal();
        Same(Trace.Read(), 'BeforePre|end|own.Pre|AfterPre|end|BeforeAGR|own.AGR|AfterAGR|end|BeforeAGR|own.AGR|AfterAGR|end|BeforePost|end|own.Post|AfterPost|end');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure RunModal_Skip_AfterAGR()
    begin
        Start('Skip AfterAGR');
        Flow.RunModal();
        Same(Trace.Read(), 'BeforePre|end|own.Pre|AfterPre|end|BeforeAGR|end|own.AGR|AfterAGR|BeforeAGR|end|own.AGR|AfterAGR|BeforePost|end|own.Post|AfterPost|end');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure RunModal_Break_InAProcedure_BeforePre()
    begin
        Start('Procedure BeforePre');
        Flow.RunModal();
        Same(Trace.Read(), 'BeforePre|own.Pre|AfterPre|end|BeforePost|end|own.Post|AfterPost|end');
    end;

    [Test]
    [HandlerFunctions('PageChild')]
    procedure RunModal_Break_ItemWithAChild_BeforePre()
    begin
        Start('Break BeforePre');
        FlowChild.RunModal();
        Same(Trace.Read(), 'BeforePre|own.Pre|AfterPre|end|BeforePost|end|own.Post|AfterPost|end');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Refuses_RunModal_Skip_BeforePre()
    begin
        Start('Skip BeforePre');
        Flow.RunModal();
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Refuses_RunModal_Skip_AfterPre()
    begin
        Start('Skip AfterPre');
        Flow.RunModal();
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Refuses_RunModal_Break_BeforeAGR()
    begin
        Start('Break BeforeAGR');
        Flow.RunModal();
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Refuses_RunModal_Break_AfterAGR()
    begin
        Start('Break AfterAGR');
        Flow.RunModal();
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Refuses_RunModal_Break_BeforePost()
    begin
        Start('Break BeforePost');
        Flow.RunModal();
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Refuses_RunModal_Break_AfterPost()
    begin
        Start('Break AfterPost');
        Flow.RunModal();
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Refuses_RunModal_Quit_BeforePre()
    begin
        Start('Quit BeforePre');
        Flow.RunModal();
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Refuses_RunModal_Quit_AfterAGR()
    begin
        Start('Quit AfterAGR');
        Flow.RunModal();
    end;

    [Test]
    [HandlerFunctions('PageChild')]
    procedure Refuses_RunModal_Skip_ItemWithAChild_BeforeAGR()
    begin
        Start('Skip BeforeAGR');
        FlowChild.RunModal();
    end;

    [Test]
    [HandlerFunctions('PageChild')]
    procedure Refuses_RunModal_Skip_ItemWithAChild_AfterAGR()
    begin
        Start('Skip AfterAGR');
        FlowChild.RunModal();
    end;

    [Test]
    procedure Refuses_SaveById_Break_BeforePre()
    begin
        Start('Break BeforePre');
        Report.SaveAs(Report::"NB Flow Saved", '', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_SaveById_Skip_AfterAGR()
    begin
        Start('Skip AfterAGR');
        Report.SaveAs(Report::"NB Flow Saved", '', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_LowerIdInTheOtherApp_RequestPageTriggers()
    begin
        Start('');
        Report.SaveAs(Report::"NB Inverted Page", '', ReportFormat::Xml, Out);
    end;

    local procedure Start(Mode: Text)
    begin
        Clear(Flow);
        Clear(FlowChild);
        Trace.Restart();
        Trace.SetMode(Mode);
        Row.DeleteAll();
        Add('ROOT', 1);
        Add('NEST', 1);
        Add('ADD', 1);
        Add('ADD', 2);
        Add('CHILD', 1);
        Commit();
        Buffer.Data.CreateOutStream(Out);
    end;

    local procedure Add(NewKind: Code[10]; Number: Integer)
    begin
        Row.Init();
        Row.Kind := NewKind;
        Row."No." := Number;
        Row.Insert();
    end;

    local procedure Same(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1, expected %2', Actual, Expected);
    end;

    [RequestPageHandler]
    procedure PageOk(var Page: TestRequestPage "NB Flow")
    begin
        Page.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure PageChild(var Page: TestRequestPage "NB Flow Child")
    begin
        Page.OK().Invoke();
    end;
}
