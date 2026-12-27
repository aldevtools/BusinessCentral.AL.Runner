codeunit 59176 "NB Selected Layout Tests"
{
    Subtype = Test;

    var
        Selection: Codeunit "Design-time Report Selection";

    [Test]
    procedure SelectedWithAppId()
    begin
        Selection.SetSelectedLayout('SecondLayout', AppId());
        Save(Report::"NB Two Layouts", ReportFormat::Pdf);
        Used();
    end;

    [Test]
    procedure SelectedOverBrokenDefault()
    begin
        Selection.SetSelectedLayout('WorkingLayout', AppId());
        Save(Report::"NB Broken Default", ReportFormat::Pdf);
        Used();
    end;

    [Test]
    procedure SelectedNoAppId()
    begin
        Selection.SetSelectedLayout('SecondLayout');
        Save(Report::"NB Two Layouts", ReportFormat::Pdf);
        Used();
    end;

    [Test]
    procedure SelectedWordAndExcelFormat()
    begin
        Selection.SetSelectedLayout('SecondLayout', AppId());
        Save(Report::"NB Two Layouts", ReportFormat::Word);
        Selection.SetSelectedLayout('SecondLayout', AppId());
        Save(Report::"NB Two Layouts", ReportFormat::Excel);
        Used();
    end;

    [Test]
    procedure SelectedHtmlIsUnsupported()
    begin
        Selection.SetSelectedLayout('SecondLayout', AppId());
        asserterror Save(Report::"NB Two Layouts", ReportFormat::Html);
        Code('ReportUnsupportedFormat');
        Used();
    end;

    [Test]
    procedure XmlKeepsTheSelection()
    begin
        Selection.SetSelectedLayout('SecondLayout', AppId());
        Save(Report::"NB Two Layouts", ReportFormat::Xml);
        if Selection.GetSelectedLayout() <> 'SecondLayout' then
            Error('selection gone');
        Save(Report::"NB Two Layouts", ReportFormat::Pdf);
        Used();
    end;

    [Test]
    procedure UnknownName()
    begin
        Selection.SetSelectedLayout('NoSuchLayout', AppId());
        asserterror Save(Report::"NB Two Layouts", ReportFormat::Pdf);
        Code('ReportNoLayout');
        Used();
    end;

    [Test]
    procedure OtherLetterCase()
    begin
        Selection.SetSelectedLayout('secondlayout', AppId());
        asserterror Save(Report::"NB Two Layouts", ReportFormat::Pdf);
        Code('ReportNoLayout');
    end;

    [Test]
    procedure OtherAppId()
    var
        Other: Guid;
    begin
        Evaluate(Other, '{11111111-2222-3333-4444-555555555555}');
        Selection.SetSelectedLayout('SecondLayout', Other);
        asserterror Save(Report::"NB Two Layouts", ReportFormat::Pdf);
        Code('ReportNoLayout');
    end;

    [Test]
    procedure UnknownNameWithPreReportTrigger()
    begin
        Selection.SetSelectedLayout('NoSuchLayout', AppId());
        asserterror Save(Report::"NB With PreReport", ReportFormat::Pdf);
    end;

    [Test]
    procedure UnknownNameHtml()
    begin
        Selection.SetSelectedLayout('NoSuchLayout', AppId());
        asserterror Save(Report::"NB Two Layouts", ReportFormat::Html);
        Code('ReportNoLayout');
        Used();
    end;

    [Test]
    procedure UnknownNameWithColumnCall()
    begin
        Selection.SetSelectedLayout('NoSuchLayout', AppId());
        asserterror Save(Report::"NB Column Call", ReportFormat::Pdf);
    end;

    [Test]
    procedure SelectedWordLayout()
    begin
        Selection.SetSelectedLayout('WordLayoutNb', AppId());
        Save(Report::"NB Two Layouts", ReportFormat::Pdf);
    end;

    [Test]
    procedure SelectedExtensionLayout()
    begin
        Selection.SetSelectedLayout('ExtLayout', AppId());
        Save(Report::"NB Extended", ReportFormat::Pdf);
        Used();
    end;

    [Test]
    procedure UnknownNameOnExtendedReport()
    begin
        Selection.SetSelectedLayout('NoSuchLayout', AppId());
        asserterror Save(Report::"NB Extended", ReportFormat::Pdf);
    end;

    [Test]
    procedure WithoutRecordRef()
    var
        TempBlob: Codeunit System.Utilities."Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Selection.SetSelectedLayout('SecondLayout', AppId());
        Report.SaveAs(Report::"NB Two Layouts", '', ReportFormat::Pdf, OutStr);
    end;

    [Test]
    procedure SelectedWithBuiltinTypeSubscriber()
    var
        Events: Codeunit "NB Layout Events";
    begin
        BindSubscription(Events);
        Selection.SetSelectedLayout('SecondLayout', AppId());
        Save(Report::"NB Two Layouts", ReportFormat::Pdf);
    end;

    // Last: the binder is SingleInstance, so the subscriber stays bound.
    [Test]
    procedure SelectedWithHiddenLayoutCodeSubscriber()
    var
        Binder: Codeunit "NB Binder";
    begin
        Binder.Bind();
        Selection.SetSelectedLayout('SecondLayout', AppId());
        Save(Report::"NB Two Layouts", ReportFormat::Pdf);
    end;

    local procedure Save(ReportId: Integer; Format: ReportFormat)
    var
        Int: Record Integer;
        TempBlob: Codeunit System.Utilities."Temp Blob";
        RecRef: RecordRef;
        OutStr: OutStream;
    begin
        Int.SetRange(Number, 1, 2);
        RecRef.GetTable(Int);
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(ReportId, '', Format, OutStr, RecRef);
        if not TempBlob.HasValue() then
            Error('No output');
    end;

    local procedure Used()
    begin
        if Selection.GetSelectedLayout() <> '' then
            Error('selection still held: %1', Selection.GetSelectedLayout());
    end;

    local procedure Code(Expected: Text)
    begin
        if GetLastErrorCode() <> Expected then
            Error('%1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    local procedure AppId(): Guid
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        exit(Info.Id());
    end;
}
