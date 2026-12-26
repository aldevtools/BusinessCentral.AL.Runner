// A [ReportHandler] whose run shows the request page has no transaction for its own code.
// Every expected text is the log BC 28.5 wrote for that cell; the letters of a plan are the arms of StepsHandler.

codeunit 95299 "RHX Handler Write Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHX Assert";
        Log: Codeunit "RHX Log";

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_Run_Window_Insert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            Report.Run(Report::"RHX Page", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_Window_Insert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_VarRun_Window_Insert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            RepPage.UseRequestPage(true);
            RepPage.Run();
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_VarRunModal_Window_Insert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            RepPage.UseRequestPage(true);
            RepPage.RunModal();
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    procedure Proc_Run_Window_Insert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            Report.Run(Report::"RHX Proc", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    procedure Proc_RunModal_Window_Insert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Proc", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    procedure Proc_VarRun_Window_Insert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            RepProc.UseRequestPage(true);
            RepProc.Run();
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    procedure Proc_VarRunModal_Window_Insert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            RepProc.UseRequestPage(true);
            RepProc.RunModal();
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_Run_NoWindow_Insert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            Report.Run(Report::"RHX Page", false);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_NoWindow_Insert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", false);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_VarRun_NoWindow_Insert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            RepPage.UseRequestPage(false);
            RepPage.Run();
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_VarRunModal_NoWindow_Insert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            RepPage.UseRequestPage(false);
            RepPage.RunModal();
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_Window_Modify()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('D', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_Window_LockTable()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('L', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_Window_CodeunitRun()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('c', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;run Yes;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_Window_Procedure()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('p', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_Window_CommitInsert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('K', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_Window_Event()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('e', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    procedure Proc_RunModal_Window_Modify()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('D', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Proc", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    procedure Proc_RunModal_Window_LockTable()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('L', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Proc", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    procedure Proc_RunModal_Window_CodeunitRun()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('c', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Proc", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;run Yes;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    procedure Proc_RunModal_Window_Procedure()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('p', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Proc", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    procedure Proc_RunModal_Window_CommitInsert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('K', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Proc", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    procedure Proc_RunModal_Window_Event()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('e', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Proc", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_NoWindow_Modify()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('D', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", false);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_NoWindow_LockTable()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('L', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", false);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;found Yes;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_NoWindow_CodeunitRun()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('c', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", false);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;run Yes;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_NoWindow_Procedure()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('p', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", false);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_NoWindow_CommitInsert()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('K', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", false);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RunModal_NoWindow_Event()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('e', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", false);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Page_RunModal_Window_Insert_AutoRollback()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(false);
        Log.Set('T', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    [TransactionModel(TransactionModel::None)]
    procedure Page_RunModal_Window_Insert_None()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        if Codeunit.Run(Codeunit::"RHX Rows") then;
        Log.Set('T', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Proc_RunModal_Window_Insert_AutoRollback()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        Rows(false);
        Log.Set('T', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Proc", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;written;end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    [TransactionModel(TransactionModel::None)]
    procedure Proc_RunModal_Window_Insert_None()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        if Codeunit.Run(Codeunit::"RHX Rows") then;
        Log.Set('T', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Proc", true);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    [TransactionModel(TransactionModel::None)]
    procedure Page_RunModal_NoWindow_Insert_None()
    var
        RepPage: Report "RHX Page";
        RepProc: Report "RHX Proc";
    begin
        if Codeunit.Run(Codeunit::"RHX Rows") then;
        Log.Set('T', '', '');
        asserterror
        begin
            Report.RunModal(Report::"RHX Page", false);
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure PageHandler(var Rep: Report "RHX Page")
    begin
        Log.Add('H');
        Steps();
    end;

    [ReportHandler]
    procedure ProcHandler(var Rep: Report "RHX Proc")
    begin
        Log.Add('H');
        Steps();
    end;

    local procedure Steps()
    var
        Trig: Record "RHX Item";
        Pub: Codeunit "RHX Write Pub";
    begin
        Trig.Id := 50;
        case Log.GetPlan() of
            'T':
                Trig.Insert();
            'D':
                begin
                    Trig.Get(11);
                    Trig.Modify();
                end;
            'L':
                begin
                    Trig.LockTable();
                    Log.Add('found ' + Format(Trig.FindFirst()));
                end;
            'c':
                Log.Add('run ' + Format(Codeunit.Run(Codeunit::"RHX Writer")));
            'p':
                Write();
            'K':
                begin
                    Commit();
                    Trig.Insert();
                end;
            'e':
                Pub.OnWrite();
        end;
        Log.Add('written');
    end;

    local procedure Write()
    var
        Item: Record "RHX Item";
    begin
        Item.Id := 51;
        Item.Insert();
    end;

    local procedure Rows(WithCommit: Boolean)
    var
        Make: Codeunit "RHX Rows";
        Discard: Text;
    begin
        Make.Make();
        if WithCommit then
            Commit();
        Discard := Log.Take();
    end;
}
