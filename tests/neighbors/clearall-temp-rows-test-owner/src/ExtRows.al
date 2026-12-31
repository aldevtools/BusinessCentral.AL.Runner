// ClearAll() in the item triggers of two reportextensions, of an extension around a base item without its own
// trigger, and in an OnQueryClosePage that returns false.
report 78710 "NCA Two Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(A; "NCA Row")
        {
            trigger OnPreDataItem()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('A.Pre');
            end;

            trigger OnAfterGetRecord()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('A.After');
            end;
        }
    }
}

reportextension 78711 "NCA Two E1" extends "NCA Two Report"
{
    dataset
    {
        modify(A)
        {
            trigger OnBeforePreDataItem()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('X1.BeforePre');
            end;

            trigger OnAfterAfterGetRecord()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('X1.AfterAfter');
            end;
        }
    }
}

reportextension 78712 "NCA Two E2" extends "NCA Two Report"
{
    dataset
    {
        modify(A)
        {
            trigger OnBeforePreDataItem()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('X2.BeforePre');
            end;

            trigger OnAfterAfterGetRecord()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('X2.AfterAfter');
            end;
        }
    }
}

report 78713 "NCA NoBase Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(A; "NCA Row") { }
    }
}

reportextension 78714 "NCA NoBase Ext" extends "NCA NoBase Report"
{
    dataset
    {
        modify(A)
        {
            trigger OnBeforePreDataItem()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('X.BeforePre');
            end;

            trigger OnAfterAfterGetRecord()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('X.AfterAfter');
            end;
        }
    }
}

report 78717 "NCA Veto Report"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(A; "NCA Row") { }
    }

    requestpage
    {
        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            GroupLog: Codeunit "NCA Group Log";
        begin
            if Always then
                Clearer.DoClear();
            GroupLog.Hit('Close');
            exit(CloseAction = Action::Cancel);
        end;
    }

    var
        Clearer: Interface "NCA Clearer";
        Always: Boolean;
        Num: Integer;

    procedure Arm(NewClearer: Interface "NCA Clearer"; NewAlways: Boolean)
    begin
        Clearer := NewClearer;
        Always := NewAlways;
        Num := 5;
    end;

    procedure GetNum(): Integer
    begin
        exit(Num);
    end;
}

// A second page whose OnQueryClosePage refuses the first close, closed by the request page's own OnQueryClosePage.
page 78720 "NCA Refuser Page"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Closes += 1;
        exit(Closes > 1);
    end;

    var
        Closes: Integer;
}

report 78721 "NCA Other Veto Report"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(A; "NCA Row") { }
    }

    requestpage
    {
        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            GroupLog: Codeunit "NCA Group Log";
        begin
            Clearer.DoClear();
            if Modal then
                Page.RunModal(Page::"NCA Refuser Page")
            else begin
                Other.OpenEdit();
                Other.Close();
            end;
            GroupLog.Hit('Close');
            exit(true);
        end;
    }

    var
        Other: TestPage "NCA Refuser Page";
        Clearer: Interface "NCA Clearer";
        Modal: Boolean;

    procedure Arm(NewClearer: Interface "NCA Clearer"; NewModal: Boolean)
    begin
        Clearer := NewClearer;
        Modal := NewModal;
    end;
}

codeunit 78718 "NCA Ext Store"
{
    var
        Two: Report "NCA Two Report";
        NoBase: Report "NCA NoBase Report";
        Veto: Report "NCA Veto Report";
        OtherVeto: Report "NCA Other Veto Report";

    procedure GoOtherVeto(NewClearer: Interface "NCA Clearer"; Modal: Boolean)
    begin
        Commit();
        OtherVeto.Arm(NewClearer, Modal);
        OtherVeto.RunModal();
    end;

    procedure Go(Which: Text)
    var
        Row: Record "NCA Row";
    begin
        Row.No := 1;
        if Row.Insert() then;
        Commit();
        case Which of
            'two':
                Two.Run();
            'nobase':
                NoBase.Run();
        end;
    end;

    procedure GoVeto(NewClearer: Interface "NCA Clearer"; Always: Boolean)
    begin
        Commit();
        Veto.Arm(NewClearer, Always);
        Veto.RunModal();
    end;

    procedure VetoNum(): Integer
    begin
        exit(Veto.GetNum());
    end;
}

codeunit 78719 "NCA Ext Tests" implements "NCA Clearer"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Ext Store";

    procedure DoClear()
    begin
        ClearAll();
    end;

    [Test]
    procedure Two_X1BeforePre()
    begin
        Fails('two', 'X1.BeforePre', 'X1.BeforePre;X2.BeforePre;A.Pre;');
    end;

    [Test]
    procedure Two_X2BeforePre()
    begin
        Fails('two', 'X2.BeforePre', 'X1.BeforePre;X2.BeforePre;A.Pre;');
    end;

    [Test]
    procedure Two_X1AfterAfter()
    begin
        Fails('two', 'X1.AfterAfter', 'X1.BeforePre;X2.BeforePre;A.Pre;A.After;X1.AfterAfter;X2.AfterAfter;');
    end;

    [Test]
    procedure Two_X2AfterAfter()
    begin
        Fails('two', 'X2.AfterAfter', 'X1.BeforePre;X2.BeforePre;A.Pre;A.After;X1.AfterAfter;X2.AfterAfter;');
    end;

    [Test]
    procedure NoBase_BeforePre()
    begin
        Fails('nobase', 'X.BeforePre', 'X.BeforePre;');
    end;

    [Test]
    procedure NoBase_AfterAfter()
    begin
        Fails('nobase', 'X.AfterAfter', 'X.BeforePre;X.AfterAfter;');
    end;

    // Business Central crashes when OnQueryClosePage cleared the holder and returned false: main's answer stays.
    [Test]
    [HandlerFunctions('VetoOk')]
    procedure Veto_runmodal_ClearOnce()
    var
        GroupLog: Codeunit "NCA Group Log";
    begin
        Clear(Store);
        GroupLog.Start(this, 'Close');
        Store.GoVeto(this, false);
        if Store.VetoNum() <> 5 then
            Error('num %1 log %2', Store.VetoNum(), GroupLog.Read());
    end;

    [Test]
    [HandlerFunctions('VetoOk')]
    procedure Veto_runmodal_ClearEveryClose()
    var
        GroupLog: Codeunit "NCA Group Log";
    begin
        Clear(Store);
        GroupLog.Start(this, '');
        Store.GoVeto(this, true);
        if Store.VetoNum() <> 5 then
            Error('num %1 log %2', Store.VetoNum(), GroupLog.Read());
    end;

    [RequestPageHandler]
    procedure VetoOk(var R: TestRequestPage "NCA Veto Report")
    begin
        R.OK().Invoke();
    end;

    // Only the request page's own false answer keeps the report's instance: another page's does not.
    [Test]
    [HandlerFunctions('OtherVetoOk')]
    procedure OtherVeto_testpage()
    begin
        Clear(Store);
        asserterror Store.GoOtherVeto(this, false);
        if GetLastErrorText() <> 'The record is not open.' then
            Error('got %1', GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('OtherVetoOk,RefuserOk')]
    procedure OtherVeto_runmodal()
    begin
        Clear(Store);
        asserterror Store.GoOtherVeto(this, true);
        if GetLastErrorText() <> 'The record is not open.' then
            Error('got %1', GetLastErrorText());
    end;

    [RequestPageHandler]
    procedure OtherVetoOk(var R: TestRequestPage "NCA Other Veto Report")
    begin
        R.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure RefuserOk(var P: TestPage "NCA Refuser Page")
    begin
        P.OK().Invoke();
    end;

    local procedure Fails(Which: Text; ActAt: Text; Expected: Text)
    var
        GroupLog: Codeunit "NCA Group Log";
    begin
        GroupLog.Start(this, ActAt);
        asserterror Store.Go(Which);
        if GetLastErrorText() <> 'The record is not open.' then
            Error('got %1, log %2', GetLastErrorText(), GroupLog.Read());
        if GroupLog.Read() <> Expected then
            Error('log %1 after %2', GroupLog.Read(), GetLastErrorText());
    end;
}
