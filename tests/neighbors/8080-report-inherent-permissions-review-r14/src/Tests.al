// One test per shape: the served ones differ from main (differences.tsv), the refused ones end as main's refusal does.
codeunit 51150 "RIR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure SaveUsed(ReportId: Integer): Boolean
    var
        Buf: Record "RIR Log" temporary;
        OutS: OutStream;
    begin
        Buf.Data.CreateOutStream(OutS);
        exit(Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS));
    end;

    local procedure SaveDropped(ReportId: Integer)
    var
        Buf: Record "RIR Log" temporary;
        OutS: OutStream;
    begin
        Buf.Data.CreateOutStream(OutS);
        Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS);
    end;

    local procedure SaveRef(ReportId: Integer; Temp: Boolean; Dropped: Boolean)
    var
        Buf: Record "RIR Log" temporary;
        Row: Record "RIR Row";
        TempRow: Record "RIR Row" temporary;
        Ref: RecordRef;
        OutS: OutStream;
        Used: Boolean;
    begin
        Buf.Data.CreateOutStream(OutS);
        if Temp then
            Ref.GetTable(TempRow)
        else
            Ref.GetTable(Row);
        if Dropped then
            Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS, Ref)
        else
            Used := Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS, Ref);
    end;

    // The control: a report without either property runs on every version, as on main.
    [Test] procedure Plain_RunIdFalse() begin Report.Run(Report::"RIR Plain", false); end;

    local procedure SaveRefState(OnRecord: Integer; OnRef: Integer)
    var
        Buf: Record "RIR Log" temporary;
        Row: Record "RIR Row";
        Ref: RecordRef;
        OutS: OutStream;
        Used: Boolean;
    begin
        Buf.Data.CreateOutStream(OutS);
        case OnRecord of
            1: Row.SetLoadFields(Row.Val);
            2: Row.ChangeCompany(CompanyName());
            3: Row.ReadIsolation := IsolationLevel::ReadUncommitted;
        end;
        Ref.GetTable(Row);
        case OnRef of
            1: Ref.SetLoadFields(2);
            2: Ref.ChangeCompany(CompanyName());
            3: Ref.ReadIsolation := IsolationLevel::ReadUncommitted;
        end;
        Used := Report.SaveAs(Report::"RIR Siblings X", '', ReportFormat::Xml, OutS, Ref);
    end;

    // Item structures (cells 1, 2, 4, 7): served.
    [Test] procedure Siblings_SaveAs() begin SaveUsed(Report::"RIR Siblings X"); end;
    [Test] procedure Siblings_SaveAs_RecordRef() begin SaveRef(Report::"RIR Siblings X", false, false); end;
    [Test] procedure Chain_SaveAs() begin SaveUsed(Report::"RIR Chain X"); end;
    [Test] procedure Forest_SaveAs() begin SaveUsed(Report::"RIR Forest X"); end;

    // The same structures, refused: the result dropped has no cell; a temporary RecordRef has none; a link on a Text field, a reference to
    // the grandparent, a view without sorting, three siblings over two tables, a chain without the reference.
    [Test] procedure Siblings_SaveAs_Dropped() begin SaveDropped(Report::"RIR Siblings X"); end;
    [Test] procedure Siblings_SaveAs_RecordRef_Dropped() begin SaveRef(Report::"RIR Siblings X", false, true); end;
    [Test] procedure Siblings_SaveAs_TemporaryRecordRef() begin SaveRef(Report::"RIR Siblings X", true, false); end;
    [Test] procedure TextLink_SaveAs() begin SaveUsed(Report::"RIR Text Link X"); end;
    [Test] procedure FarReference_SaveAs() begin SaveUsed(Report::"RIR Far Reference X"); end;
    [Test] procedure View_SaveAs() begin SaveUsed(Report::"RIR View X"); end;
    [Test] procedure ThreeTables_SaveAs() begin SaveUsed(Report::"RIR Three Tables X"); end;
    [Test] procedure ChainNoReference_SaveAs() begin SaveUsed(Report::"RIR Chain No Reference X"); end;

    // Cell 12b: a rendering section with an OnPreReport, the result dropped; with a request page there is no cell.
    [Test] procedure RenderPre_SaveAs_Dropped() begin SaveDropped(Report::"RIR Render Pre X"); end;
    [Test] procedure RenderPre_SaveAs_RecordRef_Dropped() begin SaveRef(Report::"RIR Render Pre X", false, true); end;
    [Test] procedure RenderPage_SaveAs_Dropped() begin SaveDropped(Report::"RIR Render Page X"); end;
    [Test] procedure RenderPage_RunIdFalse() begin Report.Run(Report::"RIR Render Page X", false); end;

    // Cell 11c: the request page with OnQueryClosePage, SaveAs only; Run(Id, false) has no cell.
    [Test] procedure ClosingPage_SaveAs() begin SaveUsed(Report::"RIR Closing Page X"); end;
    [Test] procedure ClosingPage_RunIdFalse() begin Report.Run(Report::"RIR Closing Page X", false); end;

    // G5_20, G5_19: served with the result used, the dropped result has no cell.
    [Test] procedure OwnTemp_SaveAs() begin SaveUsed(Report::"RIR Own Temp X"); end;
    [Test] procedure OwnTemp_SaveAs_RecordRef_Dropped() begin SaveRef(Report::"RIR Own Temp X", false, true); end;
    [Test] procedure OwnTemp_SaveAs_Dropped() begin SaveDropped(Report::"RIR Own Temp X"); end;
    [Test] procedure Order_SaveAs() begin SaveUsed(Report::"RIR Order X"); end;
    [Test] procedure Order_SaveAs_Dropped() begin SaveDropped(Report::"RIR Order X"); end;

    // A RecordRef with a state no cell set: SetLoadFields, ChangeCompany, ReadIsolation (on the record before GetTable, and on the RecordRef).
    [Test] procedure RecordRef_Plain() begin SaveRefState(0, 0); end;
    [Test] procedure RecordRef_RecordSetLoadFields() begin SaveRefState(1, 0); end;
    [Test] procedure RecordRef_RecordChangeCompany() begin SaveRefState(2, 0); end;
    [Test] procedure RecordRef_RecordReadIsolation() begin SaveRefState(3, 0); end;
    [Test] procedure RecordRef_RefSetLoadFields() begin SaveRefState(0, 1); end;
    [Test] procedure RecordRef_RefChangeCompany() begin SaveRefState(0, 2); end;
    [Test] procedure RecordRef_RefReadIsolation() begin SaveRefState(0, 3); end;

    // G3_12b :2333: an Integer item with a filter on Number, the dropped result.
    [Test] procedure IntegerPre_SaveAs_Dropped() begin SaveDropped(Report::"RIR Integer Pre X"); end;

    // Cells 23 and 24: OnPostReport alone.
    [Test] procedure PostOnly_RunIdFalse() begin Report.Run(Report::"RIR Post Only X", false); end;

    // Cells 13 to 18: the first use by a public procedure with one Text parameter. A procedure without a parameter, with an Integer
    // parameter or a var parameter has no cell.
    [Test]
    procedure FirstUse_SetGlobal()
    var
        V: Report "RIR First Use X";
    begin
        V.SetGlobal('a');
        V.UseRequestPage(false);
        V.Run();
    end;

    [Test]
    procedure FirstUse_NoParameter()
    var
        V: Report "RIR First Use X";
    begin
        V.Touch();
        V.UseRequestPage(false);
        V.Run();
    end;

    [Test]
    procedure FirstUse_IntegerParameter()
    var
        V: Report "RIR First Use X";
    begin
        V.SetNumber(1);
        V.UseRequestPage(false);
        V.Run();
    end;

    [Test]
    procedure FirstUse_VarParameter()
    var
        V: Report "RIR First Use X";
        T: Text;
    begin
        V.SetByVar(T);
        V.UseRequestPage(false);
        V.Run();
    end;
}

// Cell 28: a method attribute in a codeunit with TestPermissions = Disabled.
codeunit 51151 "RIR Method Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [TestPermissions(TestPermissions::Restrictive)]
    procedure Restrictive_PreAndPost_RunIdFalse()
    begin
        Report.Run(Report::"RIR Pre Post X", false);
    end;

    [Test]
    [TestPermissions(TestPermissions::NonRestrictive)]
    procedure NonRestrictive_PreAndPost_RunIdFalse()
    begin
        Report.Run(Report::"RIR Pre Post X", false);
    end;

    // No cell ran the attribute on a report with an item, on a report without an item and OnPostReport alone, or with Disabled.
    [Test]
    [TestPermissions(TestPermissions::Restrictive)]
    procedure Restrictive_ItemReport_RunIdFalse()
    begin
        Report.Run(Report::"RIR Item Run X", false);
    end;

    [Test]
    [TestPermissions(TestPermissions::Restrictive)]
    procedure Restrictive_PostOnly_RunIdFalse()
    begin
        Report.Run(Report::"RIR Post Only X", false);
    end;

    [Test]
    [TestPermissions(TestPermissions::Disabled)]
    procedure Disabled_PreAndPost_RunIdFalse()
    begin
        Report.Run(Report::"RIR Pre Post X", false);
    end;
}
