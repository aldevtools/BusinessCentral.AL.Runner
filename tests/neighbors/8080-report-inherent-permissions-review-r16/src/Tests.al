// One test per shape. The OnInitReport bodies no cell ran end as main's refusal does; the controls (the bodies the cells ran, the shapes
// with a data item the cells ran) are served.
codeunit 51590 "RI3 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure SaveUsed(ReportId: Integer): Boolean
    var
        Buf: Record "RI3 Log" temporary;
        OutS: OutStream;
    begin
        Buf.Data.CreateOutStream(OutS);
        exit(Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS));
    end;

    // The control: a report without either property runs on every version, as on main.
    [Test] procedure Plain_RunIdFalse() begin Report.Run(Report::"RI3 Plain", false); end;

    // OnInitReport, the bodies of the cells: empty and the logging call. Served.
    [Test] procedure InitEmpty_RunIdFalse() begin Report.Run(Report::"RI3 Init Empty X", false); end;
    [Test] procedure InitLog_RunIdFalse() begin Report.Run(Report::"RI3 Init Log X", false); end;
    [Test] procedure RdlcInitLog_SaveAs() begin SaveUsed(Report::"RI3 Rdlc Init Log X"); end;

    // OnInitReport that no cell ran: reads another table, writes, raises an error, logs through a codeunit that writes, logs with
    // a bounded Text, takes the log from anything but a global variable of the report, has a `with`, quits.
    [Test] procedure InitReadsOther_RunIdFalse() begin Report.Run(Report::"RI3 Init Reads Other X", false); end;
    [Test] procedure InitWrites_RunIdFalse() begin Report.Run(Report::"RI3 Init Writes X", false); end;
    [Test] procedure InitError_RunIdFalse() begin asserterror Report.Run(Report::"RI3 Init Error X", false); end;
    [Test] procedure InitWriterCodeunit_RunIdFalse() begin Report.Run(Report::"RI3 Init Writer X", false); end;
    [Test] procedure InitBoundedLog_RunIdFalse() begin asserterror Report.Run(Report::"RI3 Init Bounded Log X", false); end;
    [Test] procedure InitBoundedGlobal_RunIdFalse() begin asserterror Report.Run(Report::"RI3 Init Bounded Global X", false); end;
    [Test] procedure InitOwnProcLog_RunIdFalse() begin Report.Run(Report::"RI3 Init Own Proc Log X", false); end;
    [Test] procedure InitOtherProcLog_RunIdFalse() begin Report.Run(Report::"RI3 Init Other Proc Log X", false); end;
    [Test] procedure InitIndexedLog_RunIdFalse() begin Report.Run(Report::"RI3 Init Indexed Log X", false); end;
    [Test] procedure InitLocalLog_RunIdFalse() begin Report.Run(Report::"RI3 Init Local Log X", false); end;
    [Test] procedure InitWithLog_RunIdFalse() begin Report.Run(Report::"RI3 Init With Log X", false); end;
    [Test] procedure InitWithEmpty_RunIdFalse() begin Report.Run(Report::"RI3 Init With Empty X", false); end;
    [Test] procedure InitLogWith_RunIdFalse() begin Report.Run(Report::"RI3 Init Log With X", false); end;
    [Test] procedure InitQuit_RunIdFalse() begin Report.Run(Report::"RI3 Init Quit X", false); end;
    [Test] procedure RdlcInitWrites_SaveAs() begin SaveUsed(Report::"RI3 Rdlc Init Writes X"); end;

    // A ProcessingOnly report with a public procedure: served without a data item (P2), refused with one, whatever the count.
    [Test]
    procedure ProcNoItem_Variable()
    var
        V: Report "RI3 Proc No Item X";
    begin
        V.SetGlobal('a');
        V.UseRequestPage(false);
        V.Run();
    end;

    [Test] procedure ProcNoItem_RunIdFalse() begin Report.Run(Report::"RI3 Proc No Item X", false); end;

    [Test]
    procedure ProcOneItem_Variable()
    var
        V: Report "RI3 Proc One Item X";
    begin
        V.SetGlobal('a');
        V.UseRequestPage(false);
        V.Run();
    end;

    [Test] procedure ProcOneItem_RunIdFalse() begin Report.Run(Report::"RI3 Proc One Item X", false); end;

    [Test]
    procedure ProcThreeItems_Variable()
    var
        V: Report "RI3 Proc Three Items X";
    begin
        V.SetGlobal('a');
        V.UseRequestPage(false);
        V.Run();
    end;

    [Test] procedure ProcThreeItems_RunIdFalse() begin Report.Run(Report::"RI3 Proc Three Items X", false); end;

    // Four items and no procedure (P5): served on both.
    [Test] procedure FourItems_RunIdFalse() begin Report.Run(Report::"RI3 Four Items X", false); end;
}
