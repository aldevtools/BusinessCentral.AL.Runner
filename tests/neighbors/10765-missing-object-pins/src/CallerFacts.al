// The cells of corpus tests/al-language/datatypes/codeunit/run/MissingCallerFacts.al, as a neighbor app, without those that main and this branch
// refuse or answer differently from BC (UnmeasuredCaller.al holds five of them).
codeunit 50800 "MCF State"
{
    SingleInstance = true;

    var
        Place: Text;

    procedure Set(NewPlace: Text)
    begin
        Place := NewPlace;
    end;

    procedure Is(ThisPlace: Text): Boolean
    begin
        exit(Place = ThisPlace);
    end;
}

codeunit 50801 "MCF Inner"
{
    procedure RunCodeunit()
    begin
        Codeunit.Run(99999999);
    end;

    procedure RunCodeunitGuarded()
    begin
        if Codeunit.Run(99999999) then;
    end;

    procedure RunReport()
    begin
        Report.Run(99999999);
    end;

    procedure RunReportRunModal()
    begin
        Report.RunModal(99999999);
    end;

    procedure RunReportExecute()
    begin
        Report.Execute(99999999, '');
    end;

    procedure RunReportSaveAs()
    var
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Report.SaveAs(99999999, '', ReportFormat::Xml, OutS);
    end;

    procedure RunPage()
    begin
        Page.Run(99999999);
    end;

    procedure RunPageRunModal()
    begin
        Page.RunModal(99999999);
    end;

    procedure RunXmlPort()
    begin
        Xmlport.Run(99999999);
    end;

    procedure RunXmlPortExport()
    var
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Xmlport.Export(99999999, OutS);
    end;

    procedure RunQuery()
    var
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Query.SaveAsXml(99999999, OutS);
    end;

    procedure RunTable()
    var
        Ref: RecordRef;
    begin
        Ref.Open(99999999);
    end;

    procedure RunAddTable()
    var
        Builder: FilterPageBuilder;
    begin
        Builder.AddTable('T', 99999999);
    end;

    procedure RunRecordRefGet()
    var
        Ref: RecordRef;
        NoTable: RecordId;
    begin
        Ref.Get(NoTable);
    end;

    procedure RunCodeunitRecord()
    var
        Row: Record "MCF Row";
    begin
        Codeunit.Run(99999999, Row);
    end;

    procedure RunPageRecord()
    var
        Row: Record "MCF Row";
    begin
        Page.Run(99999999, Row);
    end;

    procedure RunPageRunModalRecord()
    var
        Row: Record "MCF Row";
    begin
        Page.RunModal(99999999, Row);
    end;

    procedure RunReportArguments()
    var
        Row: Record "MCF Row";
    begin
        Report.Run(99999999, false, false, Row);
    end;

    procedure RunReportRunModalArguments()
    var
        Row: Record "MCF Row";
    begin
        Report.RunModal(99999999, false, false, Row);
    end;

    procedure RunXmlPortArguments()
    begin
        Xmlport.Run(99999999, false, true);
    end;

    procedure RunXmlPortImport()
    var
        InS: InStream;
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        TempRow.Data.CreateOutStream(OutS);
        TempRow.Data.CreateInStream(InS);
        Xmlport.Import(99999999, InS);
    end;

    procedure RunCreateTask()
    begin
        TaskScheduler.CreateTask(99999999, 0);
    end;

    procedure RunDefaultLayout()
    begin
        if Report.DefaultLayout(99999999) = DefaultLayout::None then;
    end;

    procedure RunRdlcLayout()
    var
        InS: InStream;
    begin
        Report.RdlcLayout(99999999, InS);
    end;

    procedure RunWordLayout()
    var
        InS: InStream;
    begin
        Report.WordLayout(99999999, InS);
    end;

    procedure RunExcelLayout()
    var
        InS: InStream;
    begin
        Report.ExcelLayout(99999999, InS);
    end;

    procedure RunWordXmlPart()
    begin
        if Report.WordXmlPart(99999999) = '' then;
    end;

    procedure RunPageNoName()
    var
        Row: Record "MCF Row";
    begin
        Page.Run('', Row);
    end;


    procedure RunBareFind()
    var
        Row: Record "MCF Row";
    begin
        Row.SetRange("No Formula", true);
        Row.FindFirst();
    end;

    procedure RunRecordRefGetOpen()
    var
        Ref: RecordRef;
        NoTable: RecordId;
    begin
        Ref.Open(Database::"MCF Row");
        Evaluate(NoTable, '99999999: 1');
        Ref.Get(NoTable);
    end;

    procedure LocalCodeunit()
    begin
        LocalRunCodeunit();
    end;

    local procedure LocalRunCodeunit()
    begin
        Codeunit.Run(99999999);
    end;

    procedure LocalCodeunitGuarded()
    begin
        LocalRunCodeunitGuarded();
    end;

    local procedure LocalRunCodeunitGuarded()
    begin
        if Codeunit.Run(99999999) then;
    end;

    procedure LocalReport()
    begin
        LocalRunReport();
    end;

    local procedure LocalRunReport()
    begin
        Report.Run(99999999);
    end;

    procedure LocalReportRunModal()
    begin
        LocalRunReportRunModal();
    end;

    local procedure LocalRunReportRunModal()
    begin
        Report.RunModal(99999999);
    end;

    procedure LocalReportExecute()
    begin
        LocalRunReportExecute();
    end;

    local procedure LocalRunReportExecute()
    begin
        Report.Execute(99999999, '');
    end;

    procedure LocalReportSaveAs()
    begin
        LocalRunReportSaveAs();
    end;

    local procedure LocalRunReportSaveAs()
    var
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Report.SaveAs(99999999, '', ReportFormat::Xml, OutS);
    end;

    procedure LocalPage()
    begin
        LocalRunPage();
    end;

    local procedure LocalRunPage()
    begin
        Page.Run(99999999);
    end;

    procedure LocalPageRunModal()
    begin
        LocalRunPageRunModal();
    end;

    local procedure LocalRunPageRunModal()
    begin
        Page.RunModal(99999999);
    end;

    procedure LocalXmlPort()
    begin
        LocalRunXmlPort();
    end;

    local procedure LocalRunXmlPort()
    begin
        Xmlport.Run(99999999);
    end;

    procedure LocalXmlPortExport()
    begin
        LocalRunXmlPortExport();
    end;

    local procedure LocalRunXmlPortExport()
    var
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Xmlport.Export(99999999, OutS);
    end;

    procedure LocalQuery()
    begin
        LocalRunQuery();
    end;

    local procedure LocalRunQuery()
    var
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Query.SaveAsXml(99999999, OutS);
    end;

    procedure LocalTable()
    begin
        LocalRunTable();
    end;

    local procedure LocalRunTable()
    var
        Ref: RecordRef;
    begin
        Ref.Open(99999999);
    end;

    procedure LocalAddTable()
    begin
        LocalRunAddTable();
    end;

    local procedure LocalRunAddTable()
    var
        Builder: FilterPageBuilder;
    begin
        Builder.AddTable('T', 99999999);
    end;

    procedure LocalRecordRefGet()
    begin
        LocalRunRecordRefGet();
    end;

    local procedure LocalRunRecordRefGet()
    var
        Ref: RecordRef;
        NoTable: RecordId;
    begin
        Ref.Get(NoTable);
    end;

    procedure LocalCodeunitRecord()
    begin
        LocalRunCodeunitRecord();
    end;

    local procedure LocalRunCodeunitRecord()
    var
        Row: Record "MCF Row";
    begin
        Codeunit.Run(99999999, Row);
    end;

    procedure LocalPageRecord()
    begin
        LocalRunPageRecord();
    end;

    local procedure LocalRunPageRecord()
    var
        Row: Record "MCF Row";
    begin
        Page.Run(99999999, Row);
    end;

    procedure LocalPageRunModalRecord()
    begin
        LocalRunPageRunModalRecord();
    end;

    local procedure LocalRunPageRunModalRecord()
    var
        Row: Record "MCF Row";
    begin
        Page.RunModal(99999999, Row);
    end;

    procedure LocalReportArguments()
    begin
        LocalRunReportArguments();
    end;

    local procedure LocalRunReportArguments()
    var
        Row: Record "MCF Row";
    begin
        Report.Run(99999999, false, false, Row);
    end;

    procedure LocalReportRunModalArguments()
    begin
        LocalRunReportRunModalArguments();
    end;

    local procedure LocalRunReportRunModalArguments()
    var
        Row: Record "MCF Row";
    begin
        Report.RunModal(99999999, false, false, Row);
    end;

    procedure LocalXmlPortArguments()
    begin
        LocalRunXmlPortArguments();
    end;

    local procedure LocalRunXmlPortArguments()
    begin
        Xmlport.Run(99999999, false, true);
    end;

    procedure LocalXmlPortImport()
    begin
        LocalRunXmlPortImport();
    end;

    local procedure LocalRunXmlPortImport()
    var
        InS: InStream;
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        TempRow.Data.CreateOutStream(OutS);
        TempRow.Data.CreateInStream(InS);
        Xmlport.Import(99999999, InS);
    end;

    [TryFunction]
    procedure TryCodeunit()
    begin
        Codeunit.Run(99999999);
    end;

    [TryFunction]
    procedure TryCodeunitGuarded()
    begin
        if Codeunit.Run(99999999) then;
    end;

    [TryFunction]
    procedure TryReport()
    begin
        Report.Run(99999999);
    end;

    [TryFunction]
    procedure TryReportRunModal()
    begin
        Report.RunModal(99999999);
    end;

    [TryFunction]
    procedure TryReportExecute()
    begin
        Report.Execute(99999999, '');
    end;

    [TryFunction]
    procedure TryReportSaveAs()
    var
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Report.SaveAs(99999999, '', ReportFormat::Xml, OutS);
    end;

    [TryFunction]
    procedure TryPage()
    begin
        Page.Run(99999999);
    end;

    [TryFunction]
    procedure TryPageRunModal()
    begin
        Page.RunModal(99999999);
    end;

    [TryFunction]
    procedure TryXmlPort()
    begin
        Xmlport.Run(99999999);
    end;

    [TryFunction]
    procedure TryXmlPortExport()
    var
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Xmlport.Export(99999999, OutS);
    end;

    [TryFunction]
    procedure TryQuery()
    var
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Query.SaveAsXml(99999999, OutS);
    end;

    [TryFunction]
    procedure TryTable()
    var
        Ref: RecordRef;
    begin
        Ref.Open(99999999);
    end;

    [TryFunction]
    procedure TryAddTable()
    var
        Builder: FilterPageBuilder;
    begin
        Builder.AddTable('T', 99999999);
    end;

    [TryFunction]
    procedure TryRecordRefGet()
    var
        Ref: RecordRef;
        NoTable: RecordId;
    begin
        Ref.Get(NoTable);
    end;

    [TryFunction]
    procedure TryCodeunitRecord()
    var
        Row: Record "MCF Row";
    begin
        Codeunit.Run(99999999, Row);
    end;

    [TryFunction]
    procedure TryPageRecord()
    var
        Row: Record "MCF Row";
    begin
        Page.Run(99999999, Row);
    end;

    [TryFunction]
    procedure TryPageRunModalRecord()
    var
        Row: Record "MCF Row";
    begin
        Page.RunModal(99999999, Row);
    end;

    [TryFunction]
    procedure TryReportArguments()
    var
        Row: Record "MCF Row";
    begin
        Report.Run(99999999, false, false, Row);
    end;

    [TryFunction]
    procedure TryReportRunModalArguments()
    var
        Row: Record "MCF Row";
    begin
        Report.RunModal(99999999, false, false, Row);
    end;

    [TryFunction]
    procedure TryXmlPortArguments()
    begin
        Xmlport.Run(99999999, false, true);
    end;

    [TryFunction]
    procedure TryXmlPortImport()
    var
        InS: InStream;
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        TempRow.Data.CreateOutStream(OutS);
        TempRow.Data.CreateInStream(InS);
        Xmlport.Import(99999999, InS);
    end;

    [TryFunction]
    procedure TryCreateTask()
    begin
        TaskScheduler.CreateTask(99999999, 0);
    end;

    [TryFunction]
    procedure TryDefaultLayout()
    begin
        if Report.DefaultLayout(99999999) = DefaultLayout::None then;
    end;

    [TryFunction]
    procedure TryRdlcLayout()
    var
        InS: InStream;
    begin
        Report.RdlcLayout(99999999, InS);
    end;

    [TryFunction]
    procedure TryWordLayout()
    var
        InS: InStream;
    begin
        Report.WordLayout(99999999, InS);
    end;

    [TryFunction]
    procedure TryExcelLayout()
    var
        InS: InStream;
    begin
        Report.ExcelLayout(99999999, InS);
    end;

    [TryFunction]
    procedure TryWordXmlPart()
    begin
        if Report.WordXmlPart(99999999) = '' then;
    end;

    [TryFunction]
    procedure TryPageNoName()
    var
        Row: Record "MCF Row";
    begin
        Page.Run('', Row);
    end;


    [TryFunction]
    procedure TryBareFind()
    var
        Row: Record "MCF Row";
    begin
        Row.SetRange("No Formula", true);
        Row.FindFirst();
    end;

    [TryFunction]
    procedure TryRecordRefGetOpen()
    var
        Ref: RecordRef;
        NoTable: RecordId;
    begin
        Ref.Open(Database::"MCF Row");
        Evaluate(NoTable, '99999999: 1');
        Ref.Get(NoTable);
    end;

    [TryFunction]
    procedure TryLocalProcedure()
    begin
        LocalRunCodeunit();
    end;

    procedure RunWithResult(): Boolean
    begin
        Codeunit.Run(99999999);
        exit(true);
    end;

    procedure RunOnRunGuarded()
    begin
        if Codeunit.Run(Codeunit::"MCF Missing OnRun") then;
    end;

    [NonDebuggable]
    procedure NonDebuggableCodeunit()
    begin
        Codeunit.Run(99999999);
    end;

    [NonDebuggable]
    procedure NonDebuggableReport()
    begin
        Report.Run(99999999);
    end;

    [NonDebuggable]
    procedure NonDebuggableTable()
    var
        Ref: RecordRef;
    begin
        Ref.Open(99999999);
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"MCF Row", 'r')]
    procedure InherentPermissionsCodeunit()
    begin
        Codeunit.Run(99999999);
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"MCF Row", 'r')]
    procedure InherentPermissionsReport()
    begin
        Report.Run(99999999);
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"MCF Row", 'r')]
    procedure InherentPermissionsTable()
    var
        Ref: RecordRef;
    begin
        Ref.Open(99999999);
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    procedure CommitBehaviorCodeunit()
    begin
        Codeunit.Run(99999999);
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    procedure CommitBehaviorReport()
    begin
        Report.Run(99999999);
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    procedure CommitBehaviorTable()
    var
        Ref: RecordRef;
    begin
        Ref.Open(99999999);
    end;

    procedure ValidateFieldRef()
    var
        Row: Record "MCF Row";
        Ref: RecordRef;
        Number: FieldRef;
    begin
        Ref.GetTable(Row);
        Number := Ref.Field(Row.FieldNo(Number));
        Number.Validate(1);
    end;

    procedure InsertRef()
    var
        Row: Record "MCF Row";
        Ref: RecordRef;
    begin
        Ref.GetTable(Row);
        Ref.Insert(true);
    end;

    procedure SetPageField(var Card: TestPage "MCF Card")
    begin
        Card.Number.SetValue(5);
    end;

    procedure RunOnRun()
    begin
        Codeunit.Run(Codeunit::"MCF Missing OnRun");
    end;

    procedure InsertRow()
    var
        Row: Record "MCF Row";
    begin
        Row.Insert(true);
    end;

    procedure ModifyRow()
    var
        Row: Record "MCF Row";
    begin
        Row.Insert();
        Row.Modify(true);
    end;

    procedure DeleteRow()
    var
        Row: Record "MCF Row";
    begin
        Row.Insert();
        Row.Delete(true);
    end;

    procedure RenameRow()
    var
        Row: Record "MCF Row";
    begin
        Row.Insert();
        Row.Rename(1);
    end;

    procedure ValidateRow()
    var
        Row: Record "MCF Row";
    begin
        Row.Validate(Number, 1);
    end;

    procedure ShowMessage()
    begin
        Message('M');
    end;

    procedure OpenCard()
    begin
        Page.RunModal(Page::"MCF Card");
    end;

    procedure CallInterface(Runner: Interface "MCF Runner")
    begin
        Runner.RunMissing();
    end;
}

codeunit 50802 "MCF Outer"
{
    procedure RunCodeunit()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunCodeunit();
    end;

    procedure RunCodeunitGuarded()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunCodeunitGuarded();
    end;

    procedure RunReport()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunReport();
    end;

    procedure RunReportRunModal()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunReportRunModal();
    end;

    procedure RunReportExecute()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunReportExecute();
    end;

    procedure RunReportSaveAs()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunReportSaveAs();
    end;

    procedure RunPage()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunPage();
    end;

    procedure RunPageRunModal()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunPageRunModal();
    end;

    procedure RunXmlPort()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunXmlPort();
    end;

    procedure RunXmlPortExport()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunXmlPortExport();
    end;

    procedure RunQuery()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunQuery();
    end;

    procedure RunTable()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunTable();
    end;

    procedure RunAddTable()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunAddTable();
    end;

    procedure RunRecordRefGet()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunRecordRefGet();
    end;

    procedure RunCodeunitRecord()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunCodeunitRecord();
    end;

    procedure RunPageRecord()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunPageRecord();
    end;

    procedure RunPageRunModalRecord()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunPageRunModalRecord();
    end;

    procedure RunReportArguments()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunReportArguments();
    end;

    procedure RunReportRunModalArguments()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunReportRunModalArguments();
    end;

    procedure RunXmlPortArguments()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunXmlPortArguments();
    end;

    procedure RunXmlPortImport()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunXmlPortImport();
    end;

    procedure RunCreateTask()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunCreateTask();
    end;

    procedure RunDefaultLayout()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunDefaultLayout();
    end;

    procedure RunRdlcLayout()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunRdlcLayout();
    end;

    procedure RunWordLayout()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunWordLayout();
    end;

    procedure RunExcelLayout()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunExcelLayout();
    end;

    procedure RunWordXmlPart()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunWordXmlPart();
    end;

    procedure RunPageNoName()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunPageNoName();
    end;


    procedure RunBareFind()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunBareFind();
    end;

    procedure RunRecordRefGetOpen()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunRecordRefGetOpen();
    end;

    procedure TryCodeunit()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryCodeunit();
    end;

    procedure TryCodeunitGuarded()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryCodeunitGuarded();
    end;

    procedure TryReport()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryReport();
    end;

    procedure TryReportRunModal()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryReportRunModal();
    end;

    procedure TryReportExecute()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryReportExecute();
    end;

    procedure TryReportSaveAs()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryReportSaveAs();
    end;

    procedure TryPage()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryPage();
    end;

    procedure TryPageRunModal()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryPageRunModal();
    end;

    procedure TryXmlPort()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryXmlPort();
    end;

    procedure TryXmlPortExport()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryXmlPortExport();
    end;

    procedure TryQuery()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryQuery();
    end;

    procedure TryTable()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryTable();
    end;

    procedure TryAddTable()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryAddTable();
    end;

    procedure TryRecordRefGet()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryRecordRefGet();
    end;

    procedure TryCodeunitRecord()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryCodeunitRecord();
    end;

    procedure TryPageRecord()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryPageRecord();
    end;

    procedure TryPageRunModalRecord()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryPageRunModalRecord();
    end;

    procedure TryReportArguments()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryReportArguments();
    end;

    procedure TryReportRunModalArguments()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryReportRunModalArguments();
    end;

    procedure TryXmlPortArguments()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryXmlPortArguments();
    end;

    procedure TryXmlPortImport()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryXmlPortImport();
    end;

    procedure TryCreateTask()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryCreateTask();
    end;

    procedure TryDefaultLayout()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryDefaultLayout();
    end;

    procedure TryRdlcLayout()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryRdlcLayout();
    end;

    procedure TryWordLayout()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryWordLayout();
    end;

    procedure TryExcelLayout()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryExcelLayout();
    end;

    procedure TryWordXmlPart()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryWordXmlPart();
    end;

    procedure TryPageNoName()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryPageNoName();
    end;


    procedure TryBareFind()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryBareFind();
    end;

    procedure TryRecordRefGetOpen()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryRecordRefGetOpen();
    end;

    [TryFunction]
    procedure TryRunCodeunit()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunCodeunit();
    end;

    [TryFunction]
    procedure TryInTryCodeunit()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.TryCodeunit();
    end;

    procedure UsedCodeunit()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryCodeunit() then;
    end;

    procedure UsedCodeunitGuarded()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryCodeunitGuarded() then;
    end;

    procedure UsedReport()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryReport() then;
    end;

    procedure UsedReportRunModal()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryReportRunModal() then;
    end;

    procedure UsedReportExecute()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryReportExecute() then;
    end;

    procedure UsedReportSaveAs()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryReportSaveAs() then;
    end;

    procedure UsedPage()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryPage() then;
    end;

    procedure UsedPageRunModal()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryPageRunModal() then;
    end;

    procedure UsedXmlPort()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryXmlPort() then;
    end;

    procedure UsedXmlPortExport()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryXmlPortExport() then;
    end;

    procedure UsedQuery()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryQuery() then;
    end;

    procedure UsedTable()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryTable() then;
    end;

    procedure UsedAddTable()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryAddTable() then;
    end;

    procedure UsedRecordRefGet()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryRecordRefGet() then;
    end;

    procedure UsedCodeunitRecord()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryCodeunitRecord() then;
    end;

    procedure UsedPageRecord()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryPageRecord() then;
    end;

    procedure UsedPageRunModalRecord()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryPageRunModalRecord() then;
    end;

    procedure UsedReportArguments()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryReportArguments() then;
    end;

    procedure UsedReportRunModalArguments()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryReportRunModalArguments() then;
    end;

    procedure UsedXmlPortArguments()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryXmlPortArguments() then;
    end;

    procedure UsedXmlPortImport()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryXmlPortImport() then;
    end;

    procedure UsedCreateTask()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryCreateTask() then;
    end;

    procedure UsedDefaultLayout()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryDefaultLayout() then;
    end;

    procedure UsedRdlcLayout()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryRdlcLayout() then;
    end;

    procedure UsedWordLayout()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryWordLayout() then;
    end;

    procedure UsedExcelLayout()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryExcelLayout() then;
    end;

    procedure UsedWordXmlPart()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryWordXmlPart() then;
    end;

    procedure UsedPageNoName()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryPageNoName() then;
    end;


    procedure UsedBareFind()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryBareFind() then;
    end;

    procedure UsedRecordRefGetOpen()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryRecordRefGetOpen() then;
    end;

    procedure UsedAssigned()
    var
        Inner: Codeunit "MCF Inner";
        Ok: Boolean;
    begin
        Ok := Inner.TryCodeunit();
    end;

    procedure UsedExit(): Boolean
    var
        Inner: Codeunit "MCF Inner";
    begin
        exit(Inner.TryCodeunit());
    end;

    procedure UsedArgument(): Text
    var
        Inner: Codeunit "MCF Inner";
    begin
        exit(Format(Inner.TryCodeunit()));
    end;

    procedure UsedLocalProcedure()
    var
        Inner: Codeunit "MCF Inner";
    begin
        if Inner.TryLocalProcedure() then;
    end;

    procedure InnerNonDebuggableCodeunit()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.NonDebuggableCodeunit();
    end;

    procedure InnerNonDebuggableReport()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.NonDebuggableReport();
    end;

    procedure InnerNonDebuggableTable()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.NonDebuggableTable();
    end;

    [NonDebuggable]
    procedure OwnNonDebuggable()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunCodeunit();
    end;

    procedure InnerInherentPermissionsCodeunit()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.InherentPermissionsCodeunit();
    end;

    procedure InnerInherentPermissionsReport()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.InherentPermissionsReport();
    end;

    procedure InnerInherentPermissionsTable()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.InherentPermissionsTable();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"MCF Row", 'r')]
    procedure OwnInherentPermissions()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunCodeunit();
    end;

    procedure InnerCommitBehaviorCodeunit()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.CommitBehaviorCodeunit();
    end;

    procedure InnerCommitBehaviorReport()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.CommitBehaviorReport();
    end;

    procedure InnerCommitBehaviorTable()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.CommitBehaviorTable();
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    procedure OwnCommitBehavior()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunCodeunit();
    end;

    procedure InsertRow()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.InsertRow();
    end;

    procedure ModifyRow()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.ModifyRow();
    end;

    procedure DeleteRow()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.DeleteRow();
    end;

    procedure RenameRow()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RenameRow();
    end;

    procedure ValidateRow()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.ValidateRow();
    end;

    procedure RunOnRun()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunOnRun();
    end;

    procedure ValidateFieldRef()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.ValidateFieldRef();
    end;

    procedure InsertRef()
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.InsertRef();
    end;

    procedure Raise()
    var
        Publisher: Codeunit "MCF Publisher";
    begin
        Publisher.RaiseCodeunit();
    end;

    procedure ViaPage()
    var
        Card: Page "MCF Card";
    begin
        Card.RunMissing();
    end;

    procedure ViaReport()
    var
        Rep: Report "MCF Report";
    begin
        Rep.RunMissing();
    end;

    procedure ViaRecordExtension()
    var
        Row: Record "MCF Row";
    begin
        Row.RunMissingInExtension();
    end;

    procedure ViaRecord()
    var
        Row: Record "MCF Row";
    begin
        Row.RunMissing();
    end;
}

codeunit 50803 "MCF Top"
{
    procedure RunCodeunit()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunCodeunit();
    end;

    procedure RunCodeunitGuarded()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunCodeunitGuarded();
    end;

    procedure RunReport()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunReport();
    end;

    procedure RunReportRunModal()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunReportRunModal();
    end;

    procedure RunReportExecute()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunReportExecute();
    end;

    procedure RunReportSaveAs()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunReportSaveAs();
    end;

    procedure RunPage()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunPage();
    end;

    procedure RunPageRunModal()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunPageRunModal();
    end;

    procedure RunXmlPort()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunXmlPort();
    end;

    procedure RunXmlPortExport()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunXmlPortExport();
    end;

    procedure RunQuery()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunQuery();
    end;

    procedure RunTable()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunTable();
    end;

    procedure RunAddTable()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunAddTable();
    end;

    procedure RunRecordRefGet()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunRecordRefGet();
    end;

    procedure RunCodeunitRecord()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunCodeunitRecord();
    end;

    procedure RunPageRecord()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunPageRecord();
    end;

    procedure RunPageRunModalRecord()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunPageRunModalRecord();
    end;

    procedure RunReportArguments()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunReportArguments();
    end;

    procedure RunReportRunModalArguments()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunReportRunModalArguments();
    end;

    procedure RunXmlPortArguments()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunXmlPortArguments();
    end;

    procedure RunXmlPortImport()
    var
        Outer: Codeunit "MCF Outer";
    begin
        Outer.RunXmlPortImport();
    end;

}

codeunit 50804 "MCF Publisher"
{
    procedure RaiseCodeunit()
    begin
        OnMissingCodeunit();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnMissingCodeunit()
    begin
    end;

    procedure RaiseReport()
    begin
        OnMissingReport();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnMissingReport()
    begin
    end;

    procedure RaiseTable()
    begin
        OnMissingTable();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnMissingTable()
    begin
    end;

    procedure RaiseXmlPort()
    begin
        OnMissingXmlPort();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnMissingXmlPort()
    begin
    end;

    procedure RaisePageRunModal()
    begin
        OnMissingPageRunModal();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnMissingPageRunModal()
    begin
    end;

    procedure RaiseBusiness()
    begin
        OnBusiness();
    end;

    [BusinessEvent(false)]
    local procedure OnBusiness()
    begin
    end;

    procedure RaiseInternal()
    begin
        OnInternal();
    end;

    [InternalEvent(false)]
    local procedure OnInternal()
    begin
    end;
}

codeunit 50805 "MCF Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MCF Publisher", 'OnMissingCodeunit', '', false, false)]
    local procedure OnOnMissingCodeunitSub()
    begin
        Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MCF Publisher", 'OnMissingReport', '', false, false)]
    local procedure OnOnMissingReportSub()
    begin
        Report.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MCF Publisher", 'OnMissingTable', '', false, false)]
    local procedure OnOnMissingTableSub()
    var
        Ref: RecordRef;
    begin
        Ref.Open(99999999);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MCF Publisher", 'OnMissingXmlPort', '', false, false)]
    local procedure OnOnMissingXmlPortSub()
    begin
        Xmlport.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MCF Publisher", 'OnMissingPageRunModal', '', false, false)]
    local procedure OnOnMissingPageRunModalSub()
    begin
        Page.RunModal(99999999);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MCF Publisher", 'OnBusiness', '', false, false)]
    local procedure OnOnBusinessSub()
    begin
        Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MCF Publisher", 'OnInternal', '', false, false)]
    local procedure OnOnInternalSub()
    begin
        Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Table, Database::"MCF Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsertEventSub()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('OnBeforeInsertEvent') then
            Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Table, Database::"MCF Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsertEventSub()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('OnAfterInsertEvent') then
            Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Table, Database::"MCF Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnAfterModifyEventSub()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('OnAfterModifyEvent') then
            Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Page, Page::"MCF Card", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpenPageEventSub()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('OnOpenPageEvent') then
            Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Page, Page::"MCF Plain Card", 'OnBeforeActionEvent', 'ActPlain', false, false)]
    local procedure OnBeforeActionEventActPlainSub()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('OnBeforeActionEvent ActPlain') then
            Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Page, Page::"MCF Plain Card", 'OnAfterActionEvent', 'ActPlain', false, false)]
    local procedure OnAfterActionEventActPlainSub()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('OnAfterActionEvent ActPlain') then
            Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Page, Page::"MCF Plain Card", 'OnBeforeActionEvent', 'ActNoTrigger', false, false)]
    local procedure OnBeforeActionEventActNoTriggerSub()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('OnBeforeActionEvent ActNoTrigger') then
            Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Page, Page::"MCF Plain Card", 'OnAfterActionEvent', 'ActNoTrigger', false, false)]
    local procedure OnAfterActionEventActNoTriggerSub()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('OnAfterActionEvent ActNoTrigger') then
            Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Page, Page::"MCF Source Card", 'OnBeforeActionEvent', 'ActPlain', false, false)]
    local procedure OnBeforeActionEventActPlainSourceSub()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('OnBeforeActionEvent ActPlain source') then
            Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Page, Page::"MCF Source Card", 'OnAfterActionEvent', 'ActPlain', false, false)]
    local procedure OnAfterActionEventActPlainSourceSub()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('OnAfterActionEvent ActPlain source') then
            Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Page, Page::"MCF Source Card", 'OnBeforeActionEvent', 'ActNoTrigger', false, false)]
    local procedure OnBeforeActionEventActNoTriggerSourceSub()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('OnBeforeActionEvent ActNoTrigger source') then
            Codeunit.Run(99999999);
    end;

    [EventSubscriber(ObjectType::Page, Page::"MCF Source Card", 'OnAfterActionEvent', 'ActNoTrigger', false, false)]
    local procedure OnAfterActionEventActNoTriggerSourceSub()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('OnAfterActionEvent ActNoTrigger source') then
            Codeunit.Run(99999999);
    end;

}

table 50809 "MCF Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(3; Data; Blob) { }
        field(4; "No Formula"; Boolean) { FieldClass = FlowField; }
        field(2; Number; Integer)
        {
            trigger OnValidate()
            var
                State: Codeunit "MCF State";
            begin
                if State.Is('OnValidate field') then
                    Codeunit.Run(99999999);
            end;

        }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnInsert()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('table OnInsert') then
            Codeunit.Run(99999999);
    end;

    trigger OnModify()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('table OnModify') then
            Codeunit.Run(99999999);
    end;

    trigger OnDelete()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('table OnDelete') then
            Codeunit.Run(99999999);
    end;

    trigger OnRename()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('table OnRename') then
            Codeunit.Run(99999999);
    end;

    procedure RunMissing()
    begin
        Codeunit.Run(99999999);
    end;

}

interface "MCF Runner"
{
    procedure RunMissing();
}

codeunit 50806 "MCF Impl" implements "MCF Runner"
{
    procedure RunMissing()
    begin
        Codeunit.Run(99999999);
    end;

}

codeunit 50807 "MCF Missing OnRun"
{
    trigger OnRun()
    begin
        Codeunit.Run(99999999);
    end;

}

page 50810 "MCF Card"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "MCF Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
            field(Number; Rec.Number)
            {
                trigger OnValidate()
                var
                    State: Codeunit "MCF State";
                begin
                    if State.Is('control OnValidate') then
                        Codeunit.Run(99999999);
                end;

            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ActCodeunit)
            {
                trigger OnAction()
                begin
                    Codeunit.Run(99999999);
                end;

            }
            action(ActReport)
            {
                trigger OnAction()
                begin
                    Report.Run(99999999);
                end;

            }
            action(ActReportRunModal)
            {
                trigger OnAction()
                begin
                    Report.RunModal(99999999);
                end;

            }
            action(ActPageRunModal)
            {
                trigger OnAction()
                begin
                    Page.RunModal(99999999);
                end;

            }
            action(ActXmlPort)
            {
                trigger OnAction()
                begin
                    Xmlport.Run(99999999);
                end;

            }
            action(ActTable)
            {
                trigger OnAction()
                var
                    Ref: RecordRef;
                begin
                    Ref.Open(99999999);
                end;

            }
            action(ActRunObject)
            {
                RunObject = codeunit "MCF Missing OnRun";
            }
            action(ActHelper)
            {
                trigger OnAction()
                var
                    Inner: Codeunit "MCF Inner";
                begin
                    Inner.RunCodeunit();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('page OnOpenPage') then
            Codeunit.Run(99999999);
        if State.Is('page OnOpenPage helper') then
            Inner.RunCodeunit();
    end;

    trigger OnInit()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('page OnInit') then
            Codeunit.Run(99999999);
        if State.Is('page OnInit helper') then
            Inner.RunCodeunit();
    end;

    trigger OnAfterGetRecord()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('page OnAfterGetRecord') then
            Codeunit.Run(99999999);
        if State.Is('page OnAfterGetRecord helper') then
            Inner.RunCodeunit();
    end;

    trigger OnAfterGetCurrRecord()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('page OnAfterGetCurrRecord') then
            Codeunit.Run(99999999);
        if State.Is('page OnAfterGetCurrRecord helper') then
            Inner.RunCodeunit();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('page OnNewRecord') then
            Codeunit.Run(99999999);
        if State.Is('page OnNewRecord helper') then
            Inner.RunCodeunit();
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('page OnInsertRecord') then
            Codeunit.Run(99999999);
        if State.Is('page OnInsertRecord helper') then
            Inner.RunCodeunit();
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('page OnModifyRecord') then
            Codeunit.Run(99999999);
        if State.Is('page OnModifyRecord helper') then
            Inner.RunCodeunit();
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('page OnDeleteRecord') then
            Codeunit.Run(99999999);
        if State.Is('page OnDeleteRecord helper') then
            Inner.RunCodeunit();
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('page OnQueryClosePage') then
            Codeunit.Run(99999999);
        if State.Is('page OnQueryClosePage helper') then
            Inner.RunCodeunit();
        exit(true);
    end;

    trigger OnClosePage()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('page OnClosePage') then
            Codeunit.Run(99999999);
        if State.Is('page OnClosePage helper') then
            Inner.RunCodeunit();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('page OnFindRecord') then
            Codeunit.Run(99999999);
        if State.Is('page OnFindRecord helper') then
            Inner.RunCodeunit();
        exit(Rec.Find(Which));
    end;

    procedure RunMissing()
    begin
        Codeunit.Run(99999999);
    end;

}

report 50812 "MCF Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnPreDataItem()
            var
                Inner: Codeunit "MCF Inner";
                State: Codeunit "MCF State";
            begin
                if State.Is('report OnPreDataItem') then
                    Codeunit.Run(99999999);
                if State.Is('report OnPreDataItem helper') then
                    Inner.RunCodeunit();
            end;

            trigger OnAfterGetRecord()
            var
                Inner: Codeunit "MCF Inner";
                State: Codeunit "MCF State";
            begin
                if State.Is('report OnAfterGetRecord') then
                    Codeunit.Run(99999999);
                if State.Is('report OnAfterGetRecord helper') then
                    Inner.RunCodeunit();
            end;

            trigger OnPostDataItem()
            var
                Inner: Codeunit "MCF Inner";
                State: Codeunit "MCF State";
            begin
                if State.Is('report OnPostDataItem') then
                    Codeunit.Run(99999999);
                if State.Is('report OnPostDataItem helper') then
                    Inner.RunCodeunit();
            end;

        }
    }

    trigger OnInitReport()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('report OnInitReport') then
            Codeunit.Run(99999999);
        if State.Is('report OnInitReport helper') then
            Inner.RunCodeunit();
    end;

    trigger OnPreReport()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('report OnPreReport') then
            Codeunit.Run(99999999);
        if State.Is('report OnPreReport helper') then
            Inner.RunCodeunit();
    end;

    trigger OnPostReport()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('report OnPostReport') then
            Codeunit.Run(99999999);
        if State.Is('report OnPostReport helper') then
            Inner.RunCodeunit();
    end;

    procedure RunMissing()
    begin
        Codeunit.Run(99999999);
    end;

}

reportextension 50816 "MCF Report Ext" extends "MCF Report"
{
    trigger OnPreReport()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('extension OnPreReport') then
            Codeunit.Run(99999999);
        if State.Is('extension OnPreReport helper') then
            Inner.RunCodeunit();
    end;

}

pageextension 50814 "MCF Card Ext" extends "MCF Card"
{
    actions
    {
        addlast(Processing)
        {
            action(ActExtension)
            {
                trigger OnAction()
                begin
                    Codeunit.Run(99999999);
                end;

            }
        }
    }

    trigger OnOpenPage()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('extension OnOpenPage') then
            Codeunit.Run(99999999);
        if State.Is('extension OnOpenPage helper') then
            Inner.RunCodeunit();
    end;

    trigger OnAfterGetRecord()
    var
        State: Codeunit "MCF State";
    begin
        if State.Is('extension OnAfterGetRecord') then
            Codeunit.Run(99999999);
    end;

}

tableextension 50815 "MCF Row Ext" extends "MCF Row"
{
    trigger OnBeforeInsert()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('extension OnBeforeInsert') then
            Codeunit.Run(99999999);
        if State.Is('extension OnBeforeInsert helper') then
            Inner.RunCodeunit();
    end;

    procedure RunMissingInExtension()
    begin
        Codeunit.Run(99999999);
    end;

}

report 50811 "MCF Print Report"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }

            trigger OnAfterGetRecord()
            var
                Inner: Codeunit "MCF Inner";
                State: Codeunit "MCF State";
            begin
                if State.Is('report OnAfterGetRecord') then
                    Codeunit.Run(99999999);
                if State.Is('report OnAfterGetRecord helper') then
                    Inner.RunCodeunit();
            end;

        }
    }

    trigger OnPreReport()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('report OnPreReport') then
            Codeunit.Run(99999999);
        if State.Is('report OnPreReport helper') then
            Inner.RunCodeunit();
    end;

}

xmlport 50813 "MCF XmlPort"
{
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            tableelement(Loop; Integer)
            {
                SourceTableView = where(Number = const(1));
                UseTemporary = false;
                AutoSave = false;
                fieldelement(Number; Loop.Number) { }

                trigger OnAfterGetRecord()
                var
                    Inner: Codeunit "MCF Inner";
                    State: Codeunit "MCF State";
                begin
                    if State.Is('xmlport OnAfterGetRecord') then
                        Codeunit.Run(99999999);
                    if State.Is('xmlport OnAfterGetRecord helper') then
                        Inner.RunCodeunit();
                end;

                trigger OnPreXmlItem()
                var
                    Inner: Codeunit "MCF Inner";
                    State: Codeunit "MCF State";
                begin
                    if State.Is('xmlport OnPreXmlItem') then
                        Codeunit.Run(99999999);
                    if State.Is('xmlport OnPreXmlItem helper') then
                        Inner.RunCodeunit();
                end;

                trigger OnAfterInitRecord()
                var
                    Inner: Codeunit "MCF Inner";
                    State: Codeunit "MCF State";
                begin
                    if State.Is('xmlport OnAfterInitRecord') then
                        Codeunit.Run(99999999);
                    if State.Is('xmlport OnAfterInitRecord helper') then
                        Inner.RunCodeunit();
                end;

                trigger OnBeforeInsertRecord()
                var
                    Inner: Codeunit "MCF Inner";
                    State: Codeunit "MCF State";
                begin
                    if State.Is('xmlport OnBeforeInsertRecord') then
                        Codeunit.Run(99999999);
                    if State.Is('xmlport OnBeforeInsertRecord helper') then
                        Inner.RunCodeunit();
                end;

            }
        }
    }

    trigger OnInitXmlPort()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('xmlport OnInitXmlPort') then
            Codeunit.Run(99999999);
        if State.Is('xmlport OnInitXmlPort helper') then
            Inner.RunCodeunit();
    end;

    trigger OnPreXmlPort()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('xmlport OnPreXmlPort') then
            Codeunit.Run(99999999);
        if State.Is('xmlport OnPreXmlPort helper') then
            Inner.RunCodeunit();
    end;

    trigger OnPostXmlPort()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('xmlport OnPostXmlPort') then
            Codeunit.Run(99999999);
        if State.Is('xmlport OnPostXmlPort helper') then
            Inner.RunCodeunit();
    end;

}

xmlport 50817 "MCF Row XmlPort"
{
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "MCF Row")
            {
                fieldelement(Id; Row.Id) { }
            }
        }
    }
}

page 50814 "MCF Plain Card"
{
    PageType = Card;
    ApplicationArea = All;

    actions
    {
        area(Processing)
        {
            action(ActPlain)
            {
                trigger OnAction()
                begin
                end;
            }
            action(ActNoTrigger)
            {
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('plain OnAfterGetCurrRecord') then
            Codeunit.Run(99999999);
        if State.Is('plain OnAfterGetCurrRecord helper') then
            Inner.RunCodeunit();
    end;

}

pageextension 50815 "MCF Plain Card Ext" extends "MCF Plain Card"
{
    actions
    {
        modify(ActPlain)
        {
            trigger OnBeforeAction()
            var
                Inner: Codeunit "MCF Inner";
                State: Codeunit "MCF State";
            begin
                if State.Is('extension OnBeforeAction') then
                    Codeunit.Run(99999999);
                if State.Is('extension OnBeforeAction helper') then
                    Inner.RunCodeunit();
            end;

            trigger OnAfterAction()
            var
                Inner: Codeunit "MCF Inner";
                State: Codeunit "MCF State";
            begin
                if State.Is('extension OnAfterAction') then
                    Codeunit.Run(99999999);
                if State.Is('extension OnAfterAction helper') then
                    Inner.RunCodeunit();
            end;

        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Inner: Codeunit "MCF Inner";
        State: Codeunit "MCF State";
    begin
        if State.Is('plain extension OnAfterGetCurrRecord') then
            Codeunit.Run(99999999);
        if State.Is('plain extension OnAfterGetCurrRecord helper') then
            Inner.RunCodeunit();
    end;

}

page 50816 "MCF Source Card"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "MCF Row";

    actions
    {
        area(Processing)
        {
            action(ActPlain)
            {
                trigger OnAction()
                begin
                end;
            }
            action(ActNoTrigger)
            {
            }
            action(ActExtended)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }
}

pageextension 50817 "MCF Source Card Ext" extends "MCF Source Card"
{
    actions
    {
        modify(ActExtended)
        {
            trigger OnBeforeAction()
            var
                Inner: Codeunit "MCF Inner";
                State: Codeunit "MCF State";
            begin
                if State.Is('source extension OnBeforeAction') then
                    Codeunit.Run(99999999);
                if State.Is('source extension OnBeforeAction helper') then
                    Inner.RunCodeunit();
            end;

            trigger OnAfterAction()
            var
                Inner: Codeunit "MCF Inner";
                State: Codeunit "MCF State";
            begin
                if State.Is('source extension OnAfterAction') then
                    Codeunit.Run(99999999);
                if State.Is('source extension OnAfterAction helper') then
                    Inner.RunCodeunit();
            end;

        }
    }
}

codeunit 50808 "MCF Missing Caller Facts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure MissingCaller_Helper_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunCodeunit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunCodeunit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunCodeunit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalCodeunit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryCodeunit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Helper_CodeunitGuarded()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunCodeunitGuarded();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_CodeunitGuarded()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunCodeunitGuarded();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_CodeunitGuarded()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunCodeunitGuarded();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_CodeunitGuarded()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalCodeunitGuarded();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_CodeunitGuarded()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryCodeunitGuarded();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Helper_Report()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunReport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_Report()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunReport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_Report()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunReport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_Report()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalReport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_Report()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryReport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Helper_ReportRunModal()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunReportRunModal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_ReportRunModal()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunReportRunModal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_ReportRunModal()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunReportRunModal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_ReportRunModal()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalReportRunModal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_ReportRunModal()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryReportRunModal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Helper_ReportExecute()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunReportExecute();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_ReportExecute()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunReportExecute();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_ReportExecute()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunReportExecute();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_ReportExecute()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalReportExecute();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_ReportExecute()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryReportExecute();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Helper_Page()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunPage();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_Page()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunPage();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_Page()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunPage();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_Page()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalPage();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_Page()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryPage();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Helper_PageRunModal()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunPageRunModal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_PageRunModal()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunPageRunModal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_PageRunModal()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunPageRunModal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_PageRunModal()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalPageRunModal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_PageRunModal()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryPageRunModal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Helper_XmlPort()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunXmlPort();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_XmlPort()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunXmlPort();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_XmlPort()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunXmlPort();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_XmlPort()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalXmlPort();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_XmlPort()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryXmlPort();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Helper_XmlPortExport()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunXmlPortExport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_XmlPortExport()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunXmlPortExport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_XmlPortExport()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunXmlPortExport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_XmlPortExport()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalXmlPortExport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_XmlPortExport()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryXmlPortExport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Helper_Query()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunQuery();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Query object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_Query()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunQuery();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Query object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_Query()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunQuery();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Query object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_Query()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalQuery();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Query object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_Query()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryQuery();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Query object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Helper_Table()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_Table()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_Table()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_Table()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_Table()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Helper_AddTable()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunAddTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_AddTable()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunAddTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_AddTable()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunAddTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_AddTable()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalAddTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_AddTable()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryAddTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Helper_RecordRefGet()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunRecordRefGet();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 0 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_RecordRefGet()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunRecordRefGet();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 0 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_RecordRefGet()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunRecordRefGet();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 0 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_RecordRefGet()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalRecordRefGet();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 0 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_RecordRefGet()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryRecordRefGet();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 0 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_CodeunitRecord()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunCodeunitRecord();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_CodeunitRecord()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalCodeunitRecord();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_PageRecord()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunPageRecord();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_PageRecord()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalPageRecord();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_PageRunModalRecord()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunPageRunModalRecord();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_PageRunModalRecord()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalPageRunModalRecord();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_ReportArguments()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunReportArguments();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_ReportArguments()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalReportArguments();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_ReportRunModalArguments()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunReportRunModalArguments();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_ReportRunModalArguments()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalReportRunModalArguments();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_XmlPortArguments()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunXmlPortArguments();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_XmlPortArguments()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalXmlPortArguments();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Helper_XmlPortImport()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunXmlPortImport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_XmlPortImport()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunXmlPortImport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Deep_XmlPortImport()
    var
        Observer: Codeunit "MN Observer";
        Top: Codeunit "MCF Top";
    begin
        Initialize();

        ClearLastError();
        asserterror Top.RunXmlPortImport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_HelperLocal_XmlPortImport()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.LocalXmlPortImport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_XmlPortImport()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryXmlPortImport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_CreateTask()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunCreateTask();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_CreateTask()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryCreateTask();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_DefaultLayout()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryDefaultLayout();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_RdlcLayout()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryRdlcLayout();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_WordLayout()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryWordLayout();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_ExcelLayout()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryExcelLayout();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_WordXmlPart()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryWordXmlPart();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_PageNoName()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunPageNoName();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 0 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;


    [Test]
    procedure MissingCaller_NestedTry_PageNoName()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryPageNoName();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 0 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;


    [Test]
    procedure MissingCaller_Nested_BareFind()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunBareFind();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 0 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_BareFind()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryBareFind();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 0 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_RecordRefGetOpen()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunRecordRefGetOpen();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTry_RecordRefGetOpen()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.TryRecordRefGetOpen();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_NonDebuggable_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.InnerNonDebuggableCodeunit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_NonDebuggable_Report()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.InnerNonDebuggableReport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_NonDebuggable_Table()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.InnerNonDebuggableTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_CallerNonDebuggable()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.OwnNonDebuggable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_InherentPermissions_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.InnerInherentPermissionsCodeunit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_InherentPermissions_Report()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.InnerInherentPermissionsReport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_InherentPermissions_Table()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.InnerInherentPermissionsTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_CallerInherentPermissions()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.OwnInherentPermissions();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_CommitBehavior_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.InnerCommitBehaviorCodeunit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_CommitBehavior_Report()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.InnerCommitBehaviorReport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_CommitBehavior_Table()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.InnerCommitBehaviorTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Nested_CallerCommitBehavior()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.OwnCommitBehavior();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Subscriber_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Publisher: Codeunit "MCF Publisher";
    begin
        Initialize();

        ClearLastError();
        asserterror Publisher.RaiseCodeunit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Publisher. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Subscriber_Report()
    var
        Observer: Codeunit "MN Observer";
        Publisher: Codeunit "MCF Publisher";
    begin
        Initialize();

        ClearLastError();
        asserterror Publisher.RaiseReport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Publisher. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Subscriber_Table()
    var
        Observer: Codeunit "MN Observer";
        Publisher: Codeunit "MCF Publisher";
    begin
        Initialize();

        ClearLastError();
        asserterror Publisher.RaiseTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Publisher. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Subscriber_XmlPort()
    var
        Observer: Codeunit "MN Observer";
        Publisher: Codeunit "MCF Publisher";
    begin
        Initialize();

        ClearLastError();
        asserterror Publisher.RaiseXmlPort();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Publisher. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Subscriber_PageRunModal()
    var
        Observer: Codeunit "MN Observer";
        Publisher: Codeunit "MCF Publisher";
    begin
        Initialize();

        ClearLastError();
        asserterror Publisher.RaisePageRunModal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Publisher. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Subscriber_BusinessEvent()
    var
        Observer: Codeunit "MN Observer";
        Publisher: Codeunit "MCF Publisher";
    begin
        Initialize();

        ClearLastError();
        asserterror Publisher.RaiseBusiness();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Publisher. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Subscriber_InternalEvent()
    var
        Observer: Codeunit "MN Observer";
        Publisher: Codeunit "MCF Publisher";
    begin
        Initialize();

        ClearLastError();
        asserterror Publisher.RaiseInternal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Publisher. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Subscriber_Nested()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.Raise();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Publisher. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_TableEvent_OnBeforeInsertEvent()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Row: Record "MCF Row";
    begin
        Initialize();

        State.Set('OnBeforeInsertEvent');
        ClearLastError();
        asserterror Row.Insert();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Row. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_TableEvent_OnAfterInsertEvent()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Row: Record "MCF Row";
    begin
        Initialize();

        State.Set('OnAfterInsertEvent');
        ClearLastError();
        asserterror Row.Insert();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Row. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_TableEvent_OnAfterModifyEvent()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Row: Record "MCF Row";
    begin
        Initialize();

        State.Set('OnAfterModifyEvent');
        Row.Insert();
        ClearLastError();
        asserterror Row.Modify();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Row. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTableTrigger_Insert()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        State.Set('table OnInsert');
        ClearLastError();
        asserterror Outer.InsertRow();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTableTrigger_Modify()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        State.Set('table OnModify');
        ClearLastError();
        asserterror Outer.ModifyRow();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTableTrigger_Delete()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        State.Set('table OnDelete');
        ClearLastError();
        asserterror Outer.DeleteRow();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTableTrigger_Rename()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        State.Set('table OnRename');
        ClearLastError();
        asserterror Outer.RenameRow();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_NestedTableTrigger_Validate()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        State.Set('OnValidate field');
        ClearLastError();
        asserterror Outer.ValidateRow();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_TableProcedure_Nested()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.ViaRecord();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_TableExtension_Procedure()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.ViaRecordExtension();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_TableExtension_OnBeforeInsert()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        State.Set('extension OnBeforeInsert');
        ClearLastError();
        asserterror Outer.InsertRow();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_TableExtension_OnBeforeInsert_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        State.Set('extension OnBeforeInsert helper');
        ClearLastError();
        asserterror Outer.InsertRow();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Row Ext. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_Interface_Nested()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
        Impl: Codeunit "MCF Impl";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.CallInterface(Impl);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_OnRun_Nested()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.RunOnRun();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_OnRun_Deep()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.RunOnRun();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageProcedure_FromCodeunit()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.ViaPage();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageProcedure_FromTest()
    var
        Observer: Codeunit "MN Observer";
        Card: Page "MCF Card";
    begin
        Initialize();

        ClearLastError();
        asserterror Card.RunMissing();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportProcedure_FromCodeunit()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        asserterror Outer.ViaReport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageTrigger_OnInit()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        State.Set('page OnInit');
        ClearLastError();
        asserterror Card.OpenEdit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageTrigger_OnInit_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        State.Set('page OnInit helper');
        ClearLastError();
        asserterror Card.OpenEdit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageTrigger_OnOpenPage()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        State.Set('page OnOpenPage');
        ClearLastError();
        asserterror Card.OpenEdit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageTrigger_OnOpenPage_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        State.Set('page OnOpenPage helper');
        ClearLastError();
        asserterror Card.OpenEdit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageTrigger_OnQueryClosePage()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        Card.OpenEdit();
        State.Set('page OnQueryClosePage');
        ClearLastError();
        asserterror Card.Close();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'Unhandled UI: Message You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'MissingUIHandler');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageTrigger_OnQueryClosePage_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        Card.OpenEdit();
        State.Set('page OnQueryClosePage helper');
        ClearLastError();
        asserterror Card.Close();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'Unhandled UI: Message You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'MissingUIHandler');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageTrigger_OnModifyRecord()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        Card.OpenEdit();
        Card.Number.SetValue(5);
        State.Set('page OnModifyRecord');
        ClearLastError();
        asserterror Card.Close();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageTrigger_OnModifyRecord_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        Card.OpenEdit();
        Card.Number.SetValue(5);
        State.Set('page OnModifyRecord helper');
        ClearLastError();
        asserterror Card.Close();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageEvent_OnOpenPage()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
    begin
        Initialize();

        State.Set('OnOpenPageEvent');
        ClearLastError();
        asserterror Card.OpenEdit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageControl_OnValidate()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        Card.OpenEdit();
        State.Set('control OnValidate');
        ClearLastError();
        asserterror Card.Number.SetValue(5);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'Validation error for Field: Number,  Message = ''You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n. (Select Refresh to discard errors)''');
        Observer.Expect('error|code', 'TestValidation');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageAction_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Card: TestPage "MCF Card";
    begin
        Initialize();

        Card.OpenView();
        ClearLastError();
        asserterror Card.ActCodeunit.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageAction_Report()
    var
        Observer: Codeunit "MN Observer";
        Card: TestPage "MCF Card";
    begin
        Initialize();

        Card.OpenView();
        ClearLastError();
        asserterror Card.ActReport.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageAction_ReportRunModal()
    var
        Observer: Codeunit "MN Observer";
        Card: TestPage "MCF Card";
    begin
        Initialize();

        Card.OpenView();
        ClearLastError();
        asserterror Card.ActReportRunModal.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageAction_PageRunModal()
    var
        Observer: Codeunit "MN Observer";
        Card: TestPage "MCF Card";
    begin
        Initialize();

        Card.OpenView();
        ClearLastError();
        asserterror Card.ActPageRunModal.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageAction_XmlPort()
    var
        Observer: Codeunit "MN Observer";
        Card: TestPage "MCF Card";
    begin
        Initialize();

        Card.OpenView();
        ClearLastError();
        asserterror Card.ActXmlPort.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageAction_Table()
    var
        Observer: Codeunit "MN Observer";
        Card: TestPage "MCF Card";
    begin
        Initialize();

        Card.OpenView();
        ClearLastError();
        asserterror Card.ActTable.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageExtension_OnOpenPage()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
    begin
        Initialize();

        State.Set('extension OnOpenPage');
        ClearLastError();
        asserterror Card.OpenEdit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageExtension_OnOpenPage_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
    begin
        Initialize();

        State.Set('extension OnOpenPage helper');
        ClearLastError();
        asserterror Card.OpenEdit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card Ext. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageExtension_OnAfterGetRecord()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        State.Set('extension OnAfterGetRecord');
        ClearLastError();
        asserterror Card.OpenEdit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageExtension_OnAction()
    var
        Observer: Codeunit "MN Observer";
        Card: TestPage "MCF Card";
    begin
        Initialize();

        Card.OpenView();
        ClearLastError();
        asserterror Card.ActExtension.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PageAction_Helper()
    var
        Observer: Codeunit "MN Observer";
        Card: TestPage "MCF Card";
    begin
        Initialize();

        Card.OpenView();
        ClearLastError();
        asserterror Card.ActHelper.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure MissingCaller_PageRun_OnOpenPage()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('page OnOpenPage');
        ClearLastError();
        asserterror Page.Run(Page::"MCF Card");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('CardModalHandler')]
    procedure MissingCaller_PageRunModal_OnOpenPage()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('page OnOpenPage');
        ClearLastError();
        asserterror Page.RunModal(Page::"MCF Card");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure MissingCaller_PageVariable_OnOpenPage()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: Page "MCF Card";
    begin
        Initialize();

        State.Set('page OnOpenPage');
        ClearLastError();
        asserterror Card.Run();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportTrigger_OnInitReport()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnInitReport');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportTrigger_OnInitReport_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnInitReport helper');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportTrigger_OnPreReport()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnPreReport');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportTrigger_OnPreReport_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnPreReport helper');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportTrigger_OnPreDataItem()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnPreDataItem');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportTrigger_OnPreDataItem_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnPreDataItem helper');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportTrigger_OnAfterGetRecord()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnAfterGetRecord');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportTrigger_OnAfterGetRecord_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnAfterGetRecord helper');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportTrigger_OnPostDataItem()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnPostDataItem');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportTrigger_OnPostDataItem_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnPostDataItem helper');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportTrigger_OnPostReport()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnPostReport');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportTrigger_OnPostReport_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnPostReport helper');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportRunModal_OnPreReport()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnPreReport');
        ClearLastError();
        asserterror Report.RunModal(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportExecute_OnPreReport()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnPreReport');
        ClearLastError();
        asserterror Report.Execute(Report::"MCF Report", '');
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportSaveAs_OnPreReport()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        State.Set('report OnPreReport');
        ClearLastError();
        asserterror Report.SaveAs(Report::"MCF Print Report", '', ReportFormat::Xml, OutS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Print Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportRunModal_OnAfterGetRecord()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnAfterGetRecord');
        ClearLastError();
        asserterror Report.RunModal(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportExecute_OnAfterGetRecord()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('report OnAfterGetRecord');
        ClearLastError();
        asserterror Report.Execute(Report::"MCF Report", '');
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportSaveAs_OnAfterGetRecord()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        State.Set('report OnAfterGetRecord');
        ClearLastError();
        asserterror Report.SaveAs(Report::"MCF Print Report", '', ReportFormat::Xml, OutS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Print Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportExtension_OnPreReport()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('extension OnPreReport');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_ReportExtension_OnPreReport_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('extension OnPreReport helper');
        ClearLastError();
        asserterror Report.Run(Report::"MCF Report");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Report Ext. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortExport_OnInitXmlPort()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        State.Set('xmlport OnInitXmlPort');
        ClearLastError();
        asserterror Xmlport.Export(Xmlport::"MCF XmlPort", OutS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortExport_OnInitXmlPort_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        State.Set('xmlport OnInitXmlPort helper');
        ClearLastError();
        asserterror Xmlport.Export(Xmlport::"MCF XmlPort", OutS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortExport_OnPreXmlPort()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        State.Set('xmlport OnPreXmlPort');
        ClearLastError();
        asserterror Xmlport.Export(Xmlport::"MCF XmlPort", OutS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortExport_OnPreXmlPort_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        State.Set('xmlport OnPreXmlPort helper');
        ClearLastError();
        asserterror Xmlport.Export(Xmlport::"MCF XmlPort", OutS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortExport_OnPreXmlItem()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        State.Set('xmlport OnPreXmlItem');
        ClearLastError();
        asserterror Xmlport.Export(Xmlport::"MCF XmlPort", OutS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortExport_OnPreXmlItem_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        State.Set('xmlport OnPreXmlItem helper');
        ClearLastError();
        asserterror Xmlport.Export(Xmlport::"MCF XmlPort", OutS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortExport_OnAfterGetRecord()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        State.Set('xmlport OnAfterGetRecord');
        ClearLastError();
        asserterror Xmlport.Export(Xmlport::"MCF XmlPort", OutS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortExport_OnAfterGetRecord_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        State.Set('xmlport OnAfterGetRecord helper');
        ClearLastError();
        asserterror Xmlport.Export(Xmlport::"MCF XmlPort", OutS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortExport_OnPostXmlPort()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        State.Set('xmlport OnPostXmlPort');
        ClearLastError();
        asserterror Xmlport.Export(Xmlport::"MCF XmlPort", OutS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortExport_OnPostXmlPort_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        State.Set('xmlport OnPostXmlPort helper');
        ClearLastError();
        asserterror Xmlport.Export(Xmlport::"MCF XmlPort", OutS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortImport_OnPreXmlPort()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
        InS: InStream;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        OutS.WriteText('<Root><Loop><Number>1</Number></Loop></Root>');
        TempRow.Data.CreateInStream(InS);
        State.Set('xmlport OnPreXmlPort');
        ClearLastError();
        asserterror Xmlport.Import(Xmlport::"MCF XmlPort", InS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortImport_OnAfterInitRecord()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
        InS: InStream;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        OutS.WriteText('<Root><Loop><Number>1</Number></Loop></Root>');
        TempRow.Data.CreateInStream(InS);
        State.Set('xmlport OnAfterInitRecord');
        ClearLastError();
        asserterror Xmlport.Import(Xmlport::"MCF XmlPort", InS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortImport_OnBeforeInsertRecord()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
        InS: InStream;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        OutS.WriteText('<Root><Loop><Number>1</Number></Loop></Root>');
        TempRow.Data.CreateInStream(InS);
        State.Set('xmlport OnBeforeInsertRecord');
        ClearLastError();
        asserterror Xmlport.Import(Xmlport::"MCF XmlPort", InS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortImport_OnPostXmlPort()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
        InS: InStream;
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        OutS.WriteText('<Root><Loop><Number>1</Number></Loop></Root>');
        TempRow.Data.CreateInStream(InS);
        State.Set('xmlport OnPostXmlPort');
        ClearLastError();
        asserterror Xmlport.Import(Xmlport::"MCF XmlPort", InS);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_XmlPortVariable_OnPreXmlPort()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        OutS: OutStream;
        TempRow: Record "MCF Row" temporary;
        Port: XmlPort "MCF XmlPort";
    begin
        Initialize();

        TempRow.Data.CreateOutStream(OutS);
        Port.SetDestination(OutS);
        State.Set('xmlport OnPreXmlPort');
        ClearLastError();
        asserterror Port.Export();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF XmlPort. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('MessageCodeunit')]
    procedure MissingCaller_MessageHandler_Codeunit()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror Message('M');
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ConfirmCodeunit')]
    procedure MissingCaller_ConfirmHandler_Codeunit()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror if Confirm('C') then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('MessageReport')]
    procedure MissingCaller_MessageHandler_Report()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror Message('M');
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ConfirmReport')]
    procedure MissingCaller_ConfirmHandler_Report()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror if Confirm('C') then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('MessagePageRunModal')]
    procedure MissingCaller_MessageHandler_PageRunModal()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror Message('M');
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ConfirmPageRunModal')]
    procedure MissingCaller_ConfirmHandler_PageRunModal()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror if Confirm('C') then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('MessageXmlPort')]
    procedure MissingCaller_MessageHandler_XmlPort()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror Message('M');
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ConfirmXmlPort')]
    procedure MissingCaller_ConfirmHandler_XmlPort()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror if Confirm('C') then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('MessageTable')]
    procedure MissingCaller_MessageHandler_Table()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror Message('M');
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ConfirmTable')]
    procedure MissingCaller_ConfirmHandler_Table()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror if Confirm('C') then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('MessageCodeunit')]
    procedure MissingCaller_MessageHandler_BelowHelper()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.ShowMessage();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('CardModalMissing')]
    procedure MissingCaller_ModalPageHandler_BelowHelper()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror Inner.OpenCard();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('MessageHelper')]
    procedure MissingCaller_MessageHandler_Helper()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror Message('M');
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ConfirmLocal')]
    procedure MissingCaller_ConfirmHandler_LocalProcedure()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror if Confirm('C') then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('MenuMissing')]
    procedure MissingCaller_StrMenuHandler_Codeunit()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror if StrMenu('A,B') = 0 then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('CardMissing')]
    procedure MissingCaller_PageHandler_Codeunit()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror Page.Run(Page::"MCF Card");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('CardModalMissing')]
    procedure MissingCaller_ModalPageHandler_Codeunit()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror Page.RunModal(Page::"MCF Card");
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('NotificationCodeunit')]
    procedure MissingCaller_NotificationHandler_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Note: Notification;
    begin
        Initialize();

        Note.Message('N');
        ClearLastError();
        asserterror Note.Send();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HyperlinkCodeunit')]
    procedure MissingCaller_HyperlinkHandler_Codeunit()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror Hyperlink('https://localhost');
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('NotificationTable')]
    procedure MissingCaller_NotificationHandler_Table()
    var
        Observer: Codeunit "MN Observer";
        Note: Notification;
    begin
        Initialize();

        Note.Message('N');
        ClearLastError();
        asserterror Note.Send();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HyperlinkTable')]
    procedure MissingCaller_HyperlinkHandler_Table()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror Hyperlink('https://localhost');
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('NotificationRecordRefGet')]
    procedure MissingCaller_NotificationHandler_RecordRefGet()
    var
        Observer: Codeunit "MN Observer";
        Note: Notification;
    begin
        Initialize();

        Note.Message('N');
        ClearLastError();
        asserterror Note.Send();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 0 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HyperlinkRecordRefGet')]
    procedure MissingCaller_HyperlinkHandler_RecordRefGet()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror Hyperlink('https://localhost');
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 0 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('NotificationRecordRefGetOpen')]
    procedure MissingCaller_NotificationHandler_RecordRefGetOpen()
    var
        Observer: Codeunit "MN Observer";
        Note: Notification;
    begin
        Initialize();

        Note.Message('N');
        ClearLastError();
        asserterror Note.Send();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HyperlinkRecordRefGetOpen')]
    procedure MissingCaller_HyperlinkHandler_RecordRefGetOpen()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror Hyperlink('https://localhost');
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('MessageRecordRefGetOpen')]
    procedure MissingCaller_MessageHandler_RecordRefGetOpen()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        asserterror Message('M');
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PlainPage_OnAfterGetCurrRecord_OpenView()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Plain Card";
    begin
        Initialize();

        State.Set('plain OnAfterGetCurrRecord');
        ClearLastError();
        asserterror Card.OpenView();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Plain Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:TargetInvocation');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PlainPageExtension_OnAfterGetCurrRecord_OpenView()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Plain Card";
    begin
        Initialize();

        State.Set('plain extension OnAfterGetCurrRecord');
        ClearLastError();
        asserterror Card.OpenView();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Plain Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:TargetInvocation');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PlainPage_OnAfterGetCurrRecord_OpenView_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Plain Card";
    begin
        Initialize();

        State.Set('plain OnAfterGetCurrRecord helper');
        ClearLastError();
        asserterror Card.OpenView();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Plain Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:TargetInvocation');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PlainPageExtension_OnAfterGetCurrRecord_OpenView_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Plain Card";
    begin
        Initialize();

        State.Set('plain extension OnAfterGetCurrRecord helper');
        ClearLastError();
        asserterror Card.OpenView();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Plain Card Ext. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:TargetInvocation');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PlainPageExtension_OnAfterGetCurrRecord_OpenEdit()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Plain Card";
    begin
        Initialize();

        State.Set('plain extension OnAfterGetCurrRecord');
        ClearLastError();
        asserterror Card.OpenEdit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Plain Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:TargetInvocation');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_PlainPageExtension_OnAfterGetCurrRecord_OpenEdit_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Plain Card";
    begin
        Initialize();

        State.Set('plain extension OnAfterGetCurrRecord helper');
        ClearLastError();
        asserterror Card.OpenEdit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Plain Card Ext. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:TargetInvocation');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_SourcePageEvent_OnBeforeActionEvent_ActPlain()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Source Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        Card.OpenView();
        State.Set('OnBeforeActionEvent ActPlain source');
        ClearLastError();
        asserterror Card.ActPlain.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Source Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_SourcePageEvent_OnAfterActionEvent_ActPlain()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Source Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        Card.OpenView();
        State.Set('OnAfterActionEvent ActPlain source');
        ClearLastError();
        asserterror Card.ActPlain.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Source Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_SourcePageEvent_OnBeforeActionEvent_ActNoTrigger()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Source Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        Card.OpenView();
        State.Set('OnBeforeActionEvent ActNoTrigger source');
        ClearLastError();
        asserterror Card.ActNoTrigger.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Source Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_SourcePageEvent_OnAfterActionEvent_ActNoTrigger()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Source Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        Card.OpenView();
        State.Set('OnAfterActionEvent ActNoTrigger source');
        ClearLastError();
        asserterror Card.ActNoTrigger.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Source Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_SourcePageExtension_OnBeforeAction()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Source Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        Card.OpenView();
        State.Set('source extension OnBeforeAction');
        ClearLastError();
        asserterror Card.ActExtended.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Source Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_SourcePageExtension_OnBeforeAction_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Source Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        Card.OpenView();
        State.Set('source extension OnBeforeAction helper');
        ClearLastError();
        asserterror Card.ActExtended.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Source Card Ext. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_SourcePageExtension_OnAfterAction()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Source Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        Card.OpenView();
        State.Set('source extension OnAfterAction');
        ClearLastError();
        asserterror Card.ActExtended.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Source Card. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_SourcePageExtension_OnAfterAction_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Card: TestPage "MCF Source Card";
        Row: Record "MCF Row";
    begin
        Initialize();

        Row.Insert();
        Card.OpenView();
        State.Set('source extension OnAfterAction helper');
        ClearLastError();
        asserterror Card.ActExtended.Invoke();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Source Card Ext. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'TestWrapped:AL');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_FieldRefValidate_FromTest()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Row: Record "MCF Row";
        Ref: RecordRef;
        Number: FieldRef;
    begin
        Initialize();

        Ref.GetTable(Row);
        Number := Ref.Field(Row.FieldNo(Number));
        State.Set('OnValidate field');
        ClearLastError();
        asserterror Number.Validate(1);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_FieldRefValidate_Nested()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        State.Set('OnValidate field');
        ClearLastError();
        asserterror Outer.ValidateFieldRef();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_FieldRefValidate_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        State.Set('OnValidate field');
        ClearLastError();
        asserterror Inner.ValidateFieldRef();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_RecordRefInsert_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        State.Set('table OnInsert');
        ClearLastError();
        asserterror Inner.InsertRef();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_RecordRefInsert_OnBeforeInsertEvent_FromTest()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Row: Record "MCF Row";
        Ref: RecordRef;
    begin
        Initialize();

        Ref.GetTable(Row);
        State.Set('OnBeforeInsertEvent');
        ClearLastError();
        asserterror Ref.Insert(true);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Row. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_RecordRefInsert_OnBeforeInsertEvent_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        State.Set('OnBeforeInsertEvent');
        ClearLastError();
        asserterror Inner.InsertRef();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Row. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_RecordRefInsert_OnAfterInsertEvent_FromTest()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Row: Record "MCF Row";
        Ref: RecordRef;
    begin
        Initialize();

        Ref.GetTable(Row);
        State.Set('OnAfterInsertEvent');
        ClearLastError();
        asserterror Ref.Insert(true);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Row. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_RecordRefInsert_OnAfterInsertEvent_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        State.Set('OnAfterInsertEvent');
        ClearLastError();
        asserterror Inner.InsertRef();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Row. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_RecordRefInsert_TableExtension_OnBeforeInsert_FromTest()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Row: Record "MCF Row";
        Ref: RecordRef;
    begin
        Initialize();

        Ref.GetTable(Row);
        State.Set('extension OnBeforeInsert');
        ClearLastError();
        asserterror Ref.Insert(true);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_RecordRefInsert_TableExtension_OnBeforeInsert_Helper()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        State.Set('extension OnBeforeInsert');
        ClearLastError();
        asserterror Inner.InsertRef();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_RecordRefInsert_FromTest()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Row: Record "MCF Row";
        Ref: RecordRef;
    begin
        Initialize();

        Ref.GetTable(Row);
        State.Set('table OnInsert');
        ClearLastError();
        asserterror Ref.Insert(true);
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_RecordRefInsert_Nested()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        State.Set('table OnInsert');
        ClearLastError();
        asserterror Outer.InsertRef();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedCodeunit();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_CodeunitGuarded()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedCodeunitGuarded();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Report()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedReport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_ReportRunModal()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedReportRunModal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_ReportExecute()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedReportExecute();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Page()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedPage();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_PageRunModal()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedPageRunModal();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_XmlPort()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedXmlPort();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_XmlPortExport()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedXmlPortExport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Query()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedQuery();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Query object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Table()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_AddTable()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedAddTable();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_RecordRefGet()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedRecordRefGet();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 0 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_CodeunitRecord()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedCodeunitRecord();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_PageRecord()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedPageRecord();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_PageRunModalRecord()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedPageRunModalRecord();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_ReportArguments()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedReportArguments();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_ReportRunModalArguments()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedReportRunModalArguments();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_XmlPortArguments()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedXmlPortArguments();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_XmlPortImport()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedXmlPortImport();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the XmlPort object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_CreateTask()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedCreateTask();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_DefaultLayout()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedDefaultLayout();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_RdlcLayout()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedRdlcLayout();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_WordLayout()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedWordLayout();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_ExcelLayout()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedExcelLayout();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_WordXmlPart()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedWordXmlPart();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_PageNoName()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedPageNoName();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Page object with the ID 0 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;


    [Test]
    procedure MissingCaller_UsedTry_BareFind()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedBareFind();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 0 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_RecordRefGetOpen()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedRecordRefGetOpen();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Codeunit_FromTest()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        if Inner.TryCodeunit() then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Codeunit_OwnProcedure()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        if TryCodeunit() then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Report_FromTest()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        if Inner.TryReport() then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Report_OwnProcedure()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        if TryReport() then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Report object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Table_FromTest()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        if Inner.TryTable() then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Table_OwnProcedure()
    var
        Observer: Codeunit "MN Observer";
    begin
        Initialize();

        ClearLastError();
        if TryTable() then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the Table object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Assignment()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedAssigned();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Exit()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        if Outer.UsedExit() then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_Argument()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        if Outer.UsedArgument() = '' then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_LocalProcedure()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        Outer.UsedLocalProcedure();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_ProcedureOfAnother()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        if Outer.TryRunCodeunit() then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedTry_StatementTryOfAnother()
    var
        Observer: Codeunit "MN Observer";
        Outer: Codeunit "MCF Outer";
    begin
        Initialize();

        ClearLastError();
        if Outer.TryInTryCodeunit() then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Outer. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedFunction_Codeunit()
    var
        Observer: Codeunit "MN Observer";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        ClearLastError();
        asserterror if Inner.RunWithResult() then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedRun_OnRun()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
        Inner: Codeunit "MCF Inner";
    begin
        Initialize();

        State.Set('OnRun');
        Commit();
        ClearLastError();
        Inner.RunOnRunGuarded();
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Inner. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure MissingCaller_UsedRun_OnRun_FromTest()
    var
        Observer: Codeunit "MN Observer";
        State: Codeunit "MCF State";
    begin
        Initialize();

        State.Set('OnRun');
        Commit();
        ClearLastError();
        if Codeunit.Run(Codeunit::"MCF Missing OnRun") then;
        Observer.ObserveError('error');
        Observer.Expect('error|text', 'You tried to invoke the CodeUnit object with the ID 99999999 from the object MCF Missing Caller Facts. An object with that ID does not exist in the current application compiled with emit version n.');
        Observer.Expect('error|code', 'AL:MetadataNotFound');
        Observer.Verify();
    end;

    [MessageHandler]
    procedure MessageCodeunit(Msg: Text[1024])
    begin
        Codeunit.Run(99999999);
    end;

    [ConfirmHandler]
    procedure ConfirmCodeunit(Question: Text[1024]; var Reply: Boolean)
    begin
        Codeunit.Run(99999999);
    end;

    [MessageHandler]
    procedure MessageReport(Msg: Text[1024])
    begin
        Report.Run(99999999);
    end;

    [ConfirmHandler]
    procedure ConfirmReport(Question: Text[1024]; var Reply: Boolean)
    begin
        Report.Run(99999999);
    end;

    [MessageHandler]
    procedure MessagePageRunModal(Msg: Text[1024])
    begin
        Page.RunModal(99999999);
    end;

    [ConfirmHandler]
    procedure ConfirmPageRunModal(Question: Text[1024]; var Reply: Boolean)
    begin
        Page.RunModal(99999999);
    end;

    [MessageHandler]
    procedure MessageXmlPort(Msg: Text[1024])
    begin
        Xmlport.Run(99999999);
    end;

    [ConfirmHandler]
    procedure ConfirmXmlPort(Question: Text[1024]; var Reply: Boolean)
    begin
        Xmlport.Run(99999999);
    end;

    [MessageHandler]
    procedure MessageTable(Msg: Text[1024])
    var
        Ref: RecordRef;
    begin
        Ref.Open(99999999);
    end;

    [ConfirmHandler]
    procedure ConfirmTable(Question: Text[1024]; var Reply: Boolean)
    var
        Ref: RecordRef;
    begin
        Ref.Open(99999999);
    end;

    [MessageHandler]
    procedure MessageRecordRefGetOpen(Msg: Text[1024])
    var
        Ref: RecordRef;
        NoTable: RecordId;
    begin
        Ref.Open(Database::"MCF Row");
        Evaluate(NoTable, '99999999: 1');
        Ref.Get(NoTable);
    end;

    [SendNotificationHandler]
    procedure NotificationCodeunit(var Note: Notification): Boolean
    begin
        Codeunit.Run(99999999);
    end;

    [HyperlinkHandler]
    procedure HyperlinkCodeunit(Url: Text[1024])
    begin
        Codeunit.Run(99999999);
    end;

    [SendNotificationHandler]
    procedure NotificationTable(var Note: Notification): Boolean
    var
        Ref: RecordRef;
    begin
        Ref.Open(99999999);
    end;

    [HyperlinkHandler]
    procedure HyperlinkTable(Url: Text[1024])
    var
        Ref: RecordRef;
    begin
        Ref.Open(99999999);
    end;

    [SendNotificationHandler]
    procedure NotificationRecordRefGet(var Note: Notification): Boolean
    var
        Ref: RecordRef;
        NoTable: RecordId;
    begin
        Ref.Get(NoTable);
    end;

    [HyperlinkHandler]
    procedure HyperlinkRecordRefGet(Url: Text[1024])
    var
        Ref: RecordRef;
        NoTable: RecordId;
    begin
        Ref.Get(NoTable);
    end;

    [SendNotificationHandler]
    procedure NotificationRecordRefGetOpen(var Note: Notification): Boolean
    var
        Ref: RecordRef;
        NoTable: RecordId;
    begin
        Ref.Open(Database::"MCF Row");
        Evaluate(NoTable, '99999999: 1');
        Ref.Get(NoTable);
    end;

    [HyperlinkHandler]
    procedure HyperlinkRecordRefGetOpen(Url: Text[1024])
    var
        Ref: RecordRef;
        NoTable: RecordId;
    begin
        Ref.Open(Database::"MCF Row");
        Evaluate(NoTable, '99999999: 1');
        Ref.Get(NoTable);
    end;

    [TryFunction]
    local procedure TryCodeunit()
    begin
        Codeunit.Run(99999999);
    end;

    [TryFunction]
    local procedure TryReport()
    begin
        Report.Run(99999999);
    end;

    [TryFunction]
    local procedure TryTable()
    var
        Ref: RecordRef;
    begin
        Ref.Open(99999999);
    end;

    [MessageHandler]
    procedure MessageHelper(Msg: Text[1024])
    var
        Inner: Codeunit "MCF Inner";
    begin
        Inner.RunCodeunit();
    end;

    [ConfirmHandler]
    procedure ConfirmLocal(Question: Text[1024]; var Reply: Boolean)
    begin
        LocalRun();
    end;

    local procedure LocalRun()
    begin
        Codeunit.Run(99999999);
    end;

    [StrMenuHandler]
    procedure MenuMissing(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Codeunit.Run(99999999);
    end;

    [PageHandler]
    procedure CardMissing(var Card: TestPage "MCF Card")
    begin
        Codeunit.Run(99999999);
    end;

    [ModalPageHandler]
    procedure CardModalMissing(var Card: TestPage "MCF Card")
    begin
        Codeunit.Run(99999999);
    end;

    [PageHandler]
    procedure PlainHandler(var Card: TestPage "MCF Plain Card")
    begin
    end;

    [PageHandler]
    procedure CardHandler(var Card: TestPage "MCF Card")
    begin
    end;

    [ModalPageHandler]
    procedure CardModalHandler(var Card: TestPage "MCF Card")
    begin
    end;

    local procedure Initialize()
    var
        Row: Record "MCF Row";
        State: Codeunit "MCF State";
    begin
        State.Set('');
        Row.DeleteAll();
    end;
}
