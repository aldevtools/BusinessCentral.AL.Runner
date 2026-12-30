report 50126 "P Max"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    MaximumDatasetSize = 1;
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 2)); column(TextC; Number) { } } }
}

report 50127 "P One Row"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; Number) { } } }
}

// The first run or save after a MaximumDatasetSize cancel under a subscriber to the document-ready event.
codeunit 50122 "P Ready Cancel Tests"
{
    Subtype = Test;

    var
        Sub: Codeunit "P Ready Sub";
        Out: Codeunit "Temp Blob";

    // Served: the SaveAs as Xml of another report fails once, the one after it works.
    [Test]
    procedure C_Save_FailsOnce()
    var
        O: OutStream;
    begin
        Cancel();
        Out.CreateOutStream(O);
        if Report.SaveAs(50127, '', ReportFormat::Xml, O) then
            Error('first save answered true');
        if not Report.SaveAs(50127, '', ReportFormat::Xml, O) then
            Error('second save answered false');
    end;

    // Without the subscriber the cancel leaves nothing.
    [Test]
    procedure C_NoSubscriber_Save()
    var
        O: OutStream;
    begin
        UnbindAll();
        Out.CreateOutStream(O);
        asserterror Report.SaveAs(50126, '', ReportFormat::Xml, O);
        if not Report.SaveAs(50127, '', ReportFormat::Xml, O) then
            Error('save answered false');
    end;

    // Not measured, each expected NOT RUN.
    [Test]
    procedure Refused_C_Run()
    begin
        Cancel();
        Report.Run(50127, false);
    end;

    [Test]
    procedure Refused_C_Statement()
    var
        O: OutStream;
    begin
        Cancel();
        Out.CreateOutStream(O);
        Report.SaveAs(50127, '', ReportFormat::Xml, O);
    end;

    [Test]
    procedure Refused_C_Commit()
    var
        O: OutStream;
    begin
        Cancel();
        Commit();
        Out.CreateOutStream(O);
        if Report.SaveAs(50127, '', ReportFormat::Xml, O) then;
    end;

    [Test]
    procedure Refused_C_Rollback()
    var
        O: OutStream;
    begin
        Cancel();
        asserterror Error('other');
        Out.CreateOutStream(O);
        if Report.SaveAs(50127, '', ReportFormat::Xml, O) then;
    end;

    [Test]
    procedure Refused_C_Pdf()
    var
        O: OutStream;
    begin
        Cancel();
        Out.CreateOutStream(O);
        if Report.SaveAs(50127, '', ReportFormat::Pdf, O) then;
    end;

    [Test]
    procedure Refused_C_SameReport()
    var
        O: OutStream;
    begin
        Cancel();
        Out.CreateOutStream(O);
        if Report.SaveAs(50126, '', ReportFormat::Xml, O) then;
    end;

    [Test]
    procedure Refused_C_RunCancel()
    var
        O: OutStream;
    begin
        Start();
        asserterror Report.Run(50126, false);
        Out.CreateOutStream(O);
        if Report.SaveAs(50127, '', ReportFormat::Xml, O) then;
    end;

    [Test]
    procedure C_LaterTest_1_Cancel()
    begin
        Cancel();
    end;

    [Test]
    procedure Refused_C_LaterTest_2()
    var
        O: OutStream;
    begin
        Start();
        Out.CreateOutStream(O);
        if Report.SaveAs(50127, '', ReportFormat::Xml, O) then;
    end;

    // Clearing the variable ends the binding an earlier test left.
    local procedure UnbindAll()
    begin
        Clear(Sub);
    end;

    local procedure Start()
    var
        Log: Codeunit "P Ready Log";
    begin
        Clear(Sub);
        BindSubscription(Sub);
        Log.Reset(0);
        ClearLastError();
    end;

    local procedure Cancel()
    var
        O: OutStream;
    begin
        Start();
        Out.CreateOutStream(O);
        asserterror Report.SaveAs(50126, '', ReportFormat::Xml, O);
        ClearLastError();
    end;
}
