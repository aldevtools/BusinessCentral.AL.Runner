// ClearAll() in a running report: the whole item trigger group runs before the error, and the request page close
// decides by the close action and the route. Expected values: the standalone cells of the same name.
codeunit 78700 "NCA Group Log"
{
    SingleInstance = true;

    var
        Clearer: Interface "NCA Clearer";
        ActAt: Text;
        Log: Text;

    procedure Start(NewClearer: Interface "NCA Clearer"; NewActAt: Text)
    begin
        Clearer := NewClearer;
        ActAt := NewActAt;
        Log := '';
    end;

    procedure Hit(Name: Text)
    begin
        Log += Name + ';';
        if ActAt <> Name then
            exit;
        ActAt := '';
        Clearer.DoClear();
    end;

    procedure Read(): Text
    begin
        exit(Log);
    end;
}

report 78700 "NCA Group Report"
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
                GroupLog.Hit('Pre');
            end;

            trigger OnAfterGetRecord()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('After');
            end;

            trigger OnPostDataItem()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('Post');
            end;
        }
    }
}

reportextension 78700 "NCA Group Report Ext" extends "NCA Group Report"
{
    dataset
    {
        modify(A)
        {
            trigger OnBeforePreDataItem()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('BeforePre');
            end;

            trigger OnAfterPreDataItem()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('AfterPre');
            end;

            trigger OnBeforeAfterGetRecord()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('BeforeAfter');
            end;

            trigger OnAfterAfterGetRecord()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('AfterAfter');
            end;
        }
    }
}

// A child item while the parent item has a column.
report 78701 "NCA Child Item Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(A; "NCA Row")
        {
            column(No; No) { }

            dataitem(B; "NCA Row")
            {
                trigger OnAfterGetRecord()
                var
                    GroupLog: Codeunit "NCA Group Log";
                begin
                    GroupLog.Hit('After');
                end;
            }
        }
    }
}

// Two items beside each other; the other one has a column.
report 78702 "NCA Column Before Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(A; "NCA Row")
        {
            column(No; No) { }
        }
        dataitem(B; "NCA Row")
        {
            trigger OnAfterGetRecord()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('After');
            end;
        }
    }
}

report 78703 "NCA Column After Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(A; "NCA Row")
        {
            trigger OnAfterGetRecord()
            var
                GroupLog: Codeunit "NCA Group Log";
            begin
                GroupLog.Hit('After');
            end;
        }
        dataitem(B; "NCA Row")
        {
            column(No; No) { }
        }
    }
}

report 78704 "NCA Cancel Report"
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
            GroupLog.Hit('Close');
            exit(true);
        end;
    }

    var
        Num: Integer;

    procedure Init()
    begin
        Num := 5;
    end;

    procedure GetNum(): Integer
    begin
        exit(Num);
    end;
}

codeunit 78701 "NCA Group Store"
{
    var
        XT: Report "NCA Group Report";
        Child: Report "NCA Child Item Report";
        Before: Report "NCA Column Before Report";
        After: Report "NCA Column After Report";
        Close: Report "NCA Cancel Report";

    procedure Go(Which: Text)
    var
        Row: Record "NCA Row";
    begin
        Row.No := 1;
        if Row.Insert() then;
        Commit();
        case Which of
            'group':
                XT.Run();
            'child':
                Child.Run();
            'colbefore':
                Before.Run();
            'colafter':
                After.Run();
        end;
    end;

    procedure CloseRoute(Route: Text)
    begin
        Close.Init();
        case Route of
            'run':
                Close.Run();
            'runmodal':
                Close.RunModal();
            'reqpage':
                Close.RunRequestPage();
        end;
    end;

    procedure CloseNum(): Integer
    begin
        exit(Close.GetNum());
    end;
}

codeunit 78702 "NCA Group Tests" implements "NCA Clearer"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Group Store";
        CancelPage: Boolean;

    procedure DoClear()
    begin
        ClearAll();
    end;

    [Test]
    procedure Item_XT_BeforePre()
    begin
        GroupFails('BeforePre', 'BeforePre;Pre;AfterPre;');
    end;

    [Test]
    procedure Item_XT_AfterPre()
    begin
        GroupFails('AfterPre', 'BeforePre;Pre;AfterPre;');
    end;

    [Test]
    procedure Item_XT_BeforeAfter()
    begin
        GroupFails('BeforeAfter', 'BeforePre;Pre;AfterPre;BeforeAfter;After;AfterAfter;');
    end;

    [Test]
    procedure Item_XT_AfterAfter()
    begin
        GroupFails('AfterAfter', 'BeforePre;Pre;AfterPre;BeforeAfter;After;AfterAfter;');
    end;

    [Test]
    procedure Item_XT_After()
    begin
        GroupFails('After', 'BeforePre;Pre;AfterPre;BeforeAfter;After;AfterAfter;');
    end;

    [Test]
    procedure Item_NPC_After()
    begin
        ItemFails('child');
    end;

    [Test]
    procedure Item_SB_After()
    begin
        ItemFails('colbefore');
    end;

    [Test]
    procedure Item_SA_After()
    begin
        ItemFails('colafter');
    end;

    [Test]
    [HandlerFunctions('CloseHandler')]
    procedure Close_run_Cancel_T()
    begin
        CloseGoesOn('run', true);
    end;

    [Test]
    [HandlerFunctions('CloseHandler')]
    procedure Close_runmodal_Cancel_T()
    begin
        CloseGoesOn('runmodal', true);
    end;

    [Test]
    [HandlerFunctions('CloseHandler')]
    procedure Close_reqpage_OK_T()
    begin
        CloseGoesOn('reqpage', false);
    end;

    [Test]
    [HandlerFunctions('CloseHandler')]
    procedure Close_reqpage_Cancel_T()
    begin
        CloseGoesOn('reqpage', true);
    end;

    [RequestPageHandler]
    procedure CloseHandler(var R: TestRequestPage "NCA Cancel Report")
    begin
        if CancelPage then
            R.Cancel().Invoke()
        else
            R.OK().Invoke();
    end;

    local procedure GroupFails(ActAt: Text; Expected: Text)
    var
        GroupLog: Codeunit "NCA Group Log";
    begin
        GroupLog.Start(this, ActAt);
        asserterror Store.Go('group');
        NotOpen();
        if GroupLog.Read() <> Expected then
            Error('log %1', GroupLog.Read());
    end;

    local procedure ItemFails(Which: Text)
    var
        GroupLog: Codeunit "NCA Group Log";
    begin
        GroupLog.Start(this, 'After');
        asserterror Store.Go(Which);
        NotOpen();
    end;

    local procedure CloseGoesOn(Route: Text; Cancel: Boolean)
    var
        GroupLog: Codeunit "NCA Group Log";
    begin
        CancelPage := Cancel;
        GroupLog.Start(this, 'Close');
        Store.CloseRoute(Route);
        if GroupLog.Read() <> 'Close;' then
            Error('log %1', GroupLog.Read());
        if Store.CloseNum() <> 0 then
            Error('kept %1', Store.CloseNum());
    end;

    local procedure NotOpen()
    begin
        if GetLastErrorText() <> 'The record is not open.' then
            Error('got %1', GetLastErrorText());
    end;
}
