codeunit 95295 "RHX Request Page Write Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHX Assert";
        Log: Codeunit "RHX Log";

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RequestPage_Static_Insert()
    var
        RepPage: Report "RHX Page";
        RepBare: Report "RHX Bare";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            Log.Add('rrp [' + Report.RunRequestPage(Report::"RHX Page") + ']');
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RequestPage_Variable_Insert()
    var
        RepPage: Report "RHX Page";
        RepBare: Report "RHX Bare";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            Log.Add('rrp [' + RepPage.RunRequestPage() + ']');
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('BareHandler')]
    procedure Bare_RequestPage_Static_Insert()
    var
        RepPage: Report "RHX Page";
        RepBare: Report "RHX Bare";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            Log.Add('rrp [' + Report.RunRequestPage(Report::"RHX Bare") + ']');
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('B:init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('BareHandler')]
    procedure Bare_RequestPage_Variable_Insert()
    var
        RepPage: Report "RHX Page";
        RepBare: Report "RHX Bare";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            Log.Add('rrp [' + RepBare.RunRequestPage() + ']');
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('B:init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    procedure Proc_RequestPage_Static_Insert()
    var
        RepPage: Report "RHX Page";
        RepBare: Report "RHX Bare";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            Log.Add('rrp [' + Report.RunRequestPage(Report::"RHX Proc") + ']');
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    procedure Proc_RequestPage_Variable_Insert()
    var
        RepPage: Report "RHX Page";
        RepBare: Report "RHX Bare";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('T', '', '');
        asserterror
        begin
            Log.Add('rrp [' + RepProc.RunRequestPage() + ']');
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    [TransactionModel(TransactionModel::None)]
    procedure Page_RequestPage_Static_Insert_None()
    var
        RepPage: Report "RHX Page";
        RepBare: Report "RHX Bare";
        RepProc: Report "RHX Proc";
    begin
        if Codeunit.Run(Codeunit::"RHX Rows") then;
        Log.Set('T', '', '');
        asserterror
        begin
            Log.Add('rrp [' + Report.RunRequestPage(Report::"RHX Page") + ']');
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('BareHandler')]
    [TransactionModel(TransactionModel::None)]
    procedure Bare_RequestPage_Variable_Insert_None()
    var
        RepPage: Report "RHX Page";
        RepBare: Report "RHX Bare";
        RepProc: Report "RHX Proc";
    begin
        if Codeunit.Run(Codeunit::"RHX Rows") then;
        Log.Set('T', '', '');
        asserterror
        begin
            Log.Add('rrp [' + RepBare.RunRequestPage() + ']');
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('B:init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ProcHandler')]
    [TransactionModel(TransactionModel::None)]
    procedure Proc_RequestPage_Static_Insert_None()
    var
        RepPage: Report "RHX Page";
        RepBare: Report "RHX Bare";
        RepProc: Report "RHX Proc";
    begin
        if Codeunit.Run(Codeunit::"RHX Rows") then;
        Log.Set('T', '', '');
        asserterror
        begin
            Log.Add('rrp [' + Report.RunRequestPage(Report::"RHX Proc") + ']');
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('P:init [];P:rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Page_RequestPage_Static_Insert_AutoRollback()
    var
        RepPage: Report "RHX Page";
        RepBare: Report "RHX Bare";
        RepProc: Report "RHX Proc";
    begin
        Rows(false);
        Log.Set('T', '', '');
        asserterror
        begin
            Log.Add('rrp [' + Report.RunRequestPage(Report::"RHX Page") + ']');
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;written;rrp [];end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('BareHandler')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Bare_RequestPage_Variable_Insert_AutoRollback()
    var
        RepPage: Report "RHX Page";
        RepBare: Report "RHX Bare";
        RepProc: Report "RHX Proc";
    begin
        Rows(false);
        Log.Set('T', '', '');
        asserterror
        begin
            Log.Add('rrp [' + RepBare.RunRequestPage() + ']');
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('B:init [];H;written;rrp [];end;Dialog;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RequestPage_Static_LockTable()
    var
        RepPage: Report "RHX Page";
        RepBare: Report "RHX Bare";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('L', '', '');
        asserterror
        begin
            Log.Add('rrp [' + Report.RunRequestPage(Report::"RHX Page") + ']');
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;A transaction must be started before changes can be made to the database.;DB:BWTMissing;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_RequestPage_Static_CodeunitRun()
    var
        RepPage: Report "RHX Page";
        RepBare: Report "RHX Bare";
        RepProc: Report "RHX Proc";
    begin
        Rows(true);
        Log.Set('c', '', '');
        asserterror
        begin
            Log.Add('rrp [' + Report.RunRequestPage(Report::"RHX Page") + ']');
            Error('end');
        end;
        Log.Add(GetLastErrorText());
        Log.Add(GetLastErrorCode());
        Assert.AreEqual('init [];rp.init [];H;run Yes;written;rrp [];end;Dialog;', Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure PageHandler(var Rep: Report "RHX Page")
    begin
        Log.Add('H');
        Steps();
    end;

    [ReportHandler]
    procedure BareHandler(var Rep: Report "RHX Bare")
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
