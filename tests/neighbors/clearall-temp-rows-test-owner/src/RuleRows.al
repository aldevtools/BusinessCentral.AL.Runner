// ClearAll() while a report variable runs or is called: the outcome depends on the trigger and how it ends.
report 78690 "NCA Rule Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(A; "NCA Row")
        {
            trigger OnPreDataItem()
            begin
                Hook('PreItem');
            end;

            trigger OnAfterGetRecord()
            begin
                Hook('AfterGet');
            end;
        }
        dataitem(B; "NCA Row")
        {
            trigger OnAfterGetRecord()
            begin
                Hook('Second');
            end;
        }
    }

    var
        Num: Integer;
        Site: Text;
        Ending: Text;
        Clearer: Interface "NCA Clearer";

    procedure Arm(NewClearer: Interface "NCA Clearer"; NewSite: Text; NewEnding: Text)
    begin
        Clearer := NewClearer;
        Site := NewSite;
        Ending := NewEnding;
        Num := 5;
    end;

    procedure CallBack()
    begin
        Hook('proc');
    end;

    procedure GetNum(): Integer
    begin
        exit(Num);
    end;

    local procedure Hook(Name: Text)
    begin
        if Site <> Name then
            exit;
        Site := '';
        Clearer.DoClear();
        if Ending = 'skip' then
            CurrReport.Skip();
        if Ending = 'quit' then
            CurrReport.Quit();
    end;
}

reportextension 78690 "NCA Rule Report Ext" extends "NCA Rule Report"
{
}

report 78691 "NCA Column Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(A; "NCA Row")
        {
            column(No; No) { }

            trigger OnAfterGetRecord()
            begin
                Clearer.DoClear();
            end;
        }
    }

    var
        Clearer: Interface "NCA Clearer";

    procedure Arm(NewClearer: Interface "NCA Clearer")
    begin
        Clearer := NewClearer;
    end;
}

report 78692 "NCA Close Report"
{
    ProcessingOnly = true;

    requestpage
    {
        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            Clearer.DoClear();
            exit(true);
        end;
    }

    var
        Clearer: Interface "NCA Clearer";

    procedure Arm(NewClearer: Interface "NCA Clearer")
    begin
        Clearer := NewClearer;
    end;
}

codeunit 78690 "NCA Rule Store"
{
    var
        Rp: Report "NCA Rule Report";
        Col: Report "NCA Column Report";
        Close: Report "NCA Close Report";

    procedure Go(Clearer: Interface "NCA Clearer"; Site: Text; Ending: Text; Route: Text)
    var
        Row: Record "NCA Row";
    begin
        Row.No := 1;
        if Row.Insert() then;
        Commit();
        Rp.Arm(Clearer, Site, Ending);
        // A ProcessingOnly report calls its ReportHandler only with the request page on.
        if Route = 'handler' then
            Rp.UseRequestPage(true);
        if Route = 'run' then
            Rp.Run()
        else
            Rp.RunModal();
        if Site = 'proc' then
            Rp.CallBack();
    end;

    procedure Num(): Integer
    begin
        exit(Rp.GetNum());
    end;

    procedure GoColumn(Clearer: Interface "NCA Clearer")
    var
        Row: Record "NCA Row";
    begin
        Row.No := 1;
        if Row.Insert() then;
        Col.Arm(Clearer);
        Col.Run();
    end;

    procedure GoClose(Clearer: Interface "NCA Clearer")
    begin
        Close.Arm(Clearer);
        Close.Run();
    end;
}

codeunit 78691 "NCA Rule Tests" implements "NCA Clearer"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Rule Store";

    procedure DoClear()
    begin
        ClearAll();
    end;

    [Test]
    procedure RuleSecondItemSkip()
    begin
        asserterror Store.Go(this, 'Second', 'skip', 'run');
        NotOpen();
    end;

    [Test]
    procedure RulePreItemRunModal()
    begin
        asserterror Store.Go(this, 'PreItem', '', 'modal');
        NotOpen();
        IsNew();
    end;

    [Test]
    procedure RuleAfterGetQuit()
    begin
        Store.Go(this, 'AfterGet', 'quit', 'modal');
        IsNew();
    end;

    [Test]
    procedure RuleProcedureAfterRunModal()
    begin
        Store.Go(this, 'proc', '', 'modal');
        IsNew();
    end;

    [Test]
    [HandlerFunctions('RuleHandler')]
    procedure RuleHandlerCallsProcedure()
    begin
        Store.Go(this, 'none', '', 'handler');
        IsNew();
    end;

    [Test]
    procedure RuleColumnAfterGetGoesOn()
    begin
        Store.GoColumn(this);
    end;

    [Test]
    [HandlerFunctions('CloseOk')]
    procedure RuleQueryClose()
    begin
        asserterror Store.GoClose(this);
        NotOpen();
    end;

    [ReportHandler]
    procedure RuleHandler(var R: Report "NCA Rule Report")
    begin
        R.Arm(this, 'proc', '');
        R.CallBack();
    end;

    [RequestPageHandler]
    procedure CloseOk(var R: TestRequestPage "NCA Close Report")
    begin
        R.OK().Invoke();
    end;

    local procedure NotOpen()
    begin
        if GetLastErrorText() <> 'The record is not open.' then
            Error('got %1', GetLastErrorText());
    end;

    local procedure IsNew()
    begin
        if Store.Num() <> 0 then
            Error('kept %1', Store.Num());
    end;
}
