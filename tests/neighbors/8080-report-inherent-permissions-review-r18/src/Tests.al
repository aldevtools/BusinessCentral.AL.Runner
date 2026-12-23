// One test per shape; a shape a cell ran is the control beside each one that no cell ran.
codeunit 51690 "RI8 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure SaveUsed(ReportId: Integer): Boolean
    var
        Row: Record "RI8 Row" temporary;
        OutS: OutStream;
    begin
        Row.Data.CreateOutStream(OutS);
        exit(Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS));
    end;

    local procedure SaveDropped(ReportId: Integer)
    var
        Row: Record "RI8 Row" temporary;
        OutS: OutStream;
    begin
        Row.Data.CreateOutStream(OutS);
        Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS);
    end;

    // The control without a property: runs on every version, as on main.
    [Test] procedure Plain_SaveDropped() begin SaveDropped(Report::"RI8 Plain"); end;

    // A view only the used result of a SaveAs ran (G5_19): the result used is served, dropped it is refused, whatever the blanks.
    [Test] procedure Order_SaveUsed() begin SaveUsed(Report::"RI8 Order X"); end;
    [Test] procedure Order_SaveDropped() begin SaveDropped(Report::"RI8 Order X"); end;
    [Test] procedure OrderBlank_SaveUsed() begin SaveUsed(Report::"RI8 Order Blank X"); end;
    [Test] procedure OrderBlank_SaveDropped() begin SaveDropped(Report::"RI8 Order Blank X"); end;
    [Test] procedure Filter_SaveDropped() begin SaveDropped(Report::"RI8 Filter X"); end;
    [Test] procedure FilterBlank_SaveUsed() begin SaveUsed(Report::"RI8 Filter Blank X"); end;
    [Test] procedure FilterBlank_SaveDropped() begin SaveDropped(Report::"RI8 Filter Blank X"); end;
    [Test] procedure OrderSection_SaveUsed() begin SaveUsed(Report::"RI8 Order Section X"); end;
    [Test] procedure OrderSection_RunIdFalse() begin Report.Run(Report::"RI8 Order Section X", false); end;

    // A property stated with its default value is not the property of the cells.
    [Test] procedure Temporary_SaveUsed() begin SaveUsed(Report::"RI8 Temporary X"); end;
    [Test] procedure NotTemporary_SaveUsed() begin SaveUsed(Report::"RI8 Not Temporary X"); end;
    [Test] procedure IncludeCaption_SaveUsed() begin SaveUsed(Report::"RI8 Include Caption X"); end;
    [Test] procedure NoIncludeCaption_SaveUsed() begin SaveUsed(Report::"RI8 No Include Caption X"); end;

    // The first use of a variable by a procedure: the cells' one has no attribute and an unbounded Text parameter.

    [Test]
    procedure Proc_Run()
    var
        V: Report "RI8 Proc X";
    begin
        V.SetGlobal('a');
        V.UseRequestPage(false);
        V.Run();
    end;

    [Test]
    procedure TryProcUsed_Run()
    var
        V: Report "RI8 Try Proc X";
    begin
        if V.SetGlobal('boom') then;
        V.UseRequestPage(false);
        V.Run();
    end;

    [Test]
    procedure TryProcDropped_Run()
    var
        V: Report "RI8 Try Proc X";
    begin
        V.SetGlobal('a');
        V.UseRequestPage(false);
        V.Run();
    end;

    [Test]
    procedure BoundedProc_Run()
    var
        V: Report "RI8 Bounded Proc X";
    begin
        V.SetGlobal('a');
        V.UseRequestPage(false);
        V.Run();
    end;
}
