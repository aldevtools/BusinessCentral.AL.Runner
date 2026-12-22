codeunit 88151 "NB Saved Values"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB Log";
        Options: Record "Object Options";
        Row: Record "NB Row";
        Mode: Integer;
        Seen: Text;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarSave_WritesRow()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarSave_Delete_VarRunIsBlank()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Options.DeleteAll();
        Commit();
        Mode := 1;
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarCancel_WritesNoRow()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 2;
        A.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarSetTableViewSave_Delete()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Row.SetRange(Code, 'V');
        A.SetTableView(Row);
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Options.DeleteAll();
        Commit();
        Mode := 1;
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarProcedureThenSave_Delete()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        A.Touch();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Options.DeleteAll();
        Commit();
        Mode := 1;
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarSave_Delete_StaticRunWithRecord()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Options.DeleteAll();
        Commit();
        Mode := 1;
        Report.RunModal(Report::"NB Text", true, false, Row);
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarNoPageRun_AfterSave()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        B.UseRequestPage(false);
        B.Run();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarNoPageRunModal_AfterSave()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        B.UseRequestPage(false);
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarNoPageRunModal_ProcedureFirst()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        B.Touch();
        B.UseRequestPage(false);
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarNoPageRunModal_SetTableView()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Row.SetRange(Code, 'V');
        B.SetTableView(Row);
        B.UseRequestPage(false);
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure StaticNoPageRun_AfterSave()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Report.Run(Report::"NB Text", false);
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure StaticNoPageRunModal_AfterSave()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Report.RunModal(Report::"NB Text", false);
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarExecute_AfterSave()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        B.Execute('');
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarExecute_AfterDelete()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Options.DeleteAll();
        Commit();
        B.Execute('');
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure StaticExecute_AfterSave()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Report.Execute(Report::"NB Text", '');
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarRunRequestPage_AfterSave()
    var
        A: Report "NB Text";
        B: Report "NB Text";
        P: Text;
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Mode := 1;
        P := B.RunRequestPage();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarRunRequestPage_Ok_ThenDelete_VarRun()
    var
        A: Report "NB Text";
        B: Report "NB Text";
        P: Text;
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Mode := 1;
        P := B.RunRequestPage();
        Options.DeleteAll();
        Commit();
        Mode := 0;
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarRunRequestPage_WithParameters()
    var
        A: Report "NB Text";
        B: Report "NB Text";
        C: Report "NB Text";
        P: Text;
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        P := A.RunRequestPage();
        Mode := 0;
        B.RunModal();
        Commit();
        Log.Reset();
        Mode := 1;
        C.RunRequestPage(P);
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarRunRequestPage_ProcedureFirst()
    var
        A: Report "NB Text";
        B: Report "NB Text";
        P: Text;
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        B.Touch();
        Mode := 1;
        P := B.RunRequestPage();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('IntPage')]
    procedure Int_VarSave_Delete_VarRun()
    var
        A: Report "NB Int";
        B: Report "NB Int";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Int");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Options.DeleteAll();
        Commit();
        Mode := 1;
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('IntPage')]
    procedure Int_VarSave_VarRun()
    var
        A: Report "NB Int";
        B: Report "NB Int";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Int");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Mode := 1;
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('IntPage')]
    procedure Int_VarSave_VarRunRequestPage()
    var
        A: Report "NB Int";
        B: Report "NB Int";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Int");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Mode := 1;
        B.RunRequestPage();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('ExtIntPage')]
    procedure ExtInt_VarSave_Delete_VarRun()
    var
        A: Report "NB Ext Int";
        B: Report "NB Ext Int";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Ext Int");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Options.DeleteAll();
        Commit();
        Mode := 1;
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('ExtIntPage')]
    procedure ExtInt_VarSave_VarRun()
    var
        A: Report "NB Ext Int";
        B: Report "NB Ext Int";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Ext Int");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Mode := 1;
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('ExtIntPage')]
    procedure ExtInt_VarSave_VarRunRequestPage()
    var
        A: Report "NB Ext Int";
        B: Report "NB Ext Int";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Ext Int");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Mode := 1;
        B.RunRequestPage();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('ExtChangingPage')]
    procedure ExtChanging_VarSave_Delete_VarRun()
    var
        A: Report "NB Ext Changing";
        B: Report "NB Ext Changing";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Ext Changing");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Options.DeleteAll();
        Commit();
        Mode := 1;
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('ExtChangingPage')]
    procedure ExtChanging_VarSave_VarRun()
    var
        A: Report "NB Ext Changing";
        B: Report "NB Ext Changing";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Ext Changing");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Mode := 1;
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('ExtChangingPage')]
    procedure ExtChanging_VarSave_VarRunRequestPage()
    var
        A: Report "NB Ext Changing";
        B: Report "NB Ext Changing";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Ext Changing");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Mode := 1;
        B.RunRequestPage();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('FilterPage')]
    procedure FilterOnly_VarSave_Delete_VarRun()
    var
        A: Report "NB Filter Only";
        B: Report "NB Filter Only";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Filter Only");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Options.DeleteAll();
        Commit();
        Mode := 1;
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarSave_OtherReportRowDeleted_VarRun()
    var
        A: Report "NB Text";
        B: Report "NB Text";
        OtherOptions: Record "Object Options";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        OtherOptions."Object Type" := OtherOptions."Object Type"::Report;
        OtherOptions."Object ID" := 1;
        OtherOptions."Parameter Name" := 'x';
        OtherOptions.Insert();
        Commit();
        Mode := 1;
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [Test]
    [HandlerFunctions('NoActionPage')]
    procedure NoAction_WritesNoRow()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Error('rows=%1 ran=%2', Options.Count(), Log.Get());
    end;

    [Test]
    [HandlerFunctions('FailPage')]
    procedure FailingRun_RowStays()
    var
        A: Report "NB Fail";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Fail");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        asserterror A.RunModal();
        Error('rows=%1 err=%2', Options.Count(), GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('FailPage')]
    procedure FailingRun_ValuesStay()
    var
        A: Report "NB Fail";
    begin
        Clear(Seen);
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Fail");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        asserterror A.RunModal();
        Mode := 1;
        Report.RunModal(Report::"NB Fail");
        Error('seen=%1', Seen);
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure AlRowThenSave()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Options.Init();
        Options."Parameter Name" := 'Last used options and filters';
        Options."Object ID" := Report::"NB Text";
        Options."Object Type" := Options."Object Type"::Report;
        Options."User Name" := CopyStr(UserId(), 1, MaxStrLen(Options."User Name"));
        Options."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(Options."Company Name"));
        Options."Public Visible" := true;
        Options.Insert();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Options.FindFirst();
        Mode := 1;
        B.RunModal();
        Error('rows=%1 public=%2 seen=%3', Options.Count(), Options."Public Visible", Seen);
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure SaveAgain_SystemId()
    var
        A: Report "NB Text";
        B: Report "NB Text";
        FirstId: Guid;
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Options.FindFirst();
        FirstId := Options.SystemId;
        B.RunModal();
        Commit();
        Options.FindFirst();
        Error('rows=%1 same=%2', Options.Count(), Options.SystemId = FirstId);
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [HandlerFunctions('TextPage')]
    procedure AutoRollback_Save_Twice()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Mode := 0;
        A.RunModal();
        B.RunModal();
        Error('rows=%1 ran=%2', Options.Count(), Log.Get());
    end;

    [Test]
    [HandlerFunctions('TextPage')]
    procedure WriteTransaction_Save()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Row.Code := 'W';
        if Row.Insert() then;
        Mode := 0;
        A.RunModal();
        Error('rows=%1 ran=%2', Options.Count(), Log.Get());
    end;

    [Test]
    [HandlerFunctions('XmlPage')]
    procedure SaveAsXml_Delete_VarRun()
    var
        A: Report "NB Layout";
        B: Report "NB Layout";
        C: Report "NB Layout";
        N: Integer;
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Layout");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        N := Options.Count();
        Mode := 1;
        B.RunModal();
        Commit();
        Options.DeleteAll();
        Commit();
        C.RunModal();
        Error('rows=%1 seen=%2', N, Seen);
    end;

    [Test]
    [HandlerFunctions('PdfPage')]
    procedure SaveAsPdf_Delete_VarRun()
    var
        A: Report "NB Layout";
        B: Report "NB Layout";
        C: Report "NB Layout";
        N: Integer;
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Layout");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        N := Options.Count();
        Mode := 1;
        B.RunModal();
        Commit();
        Options.DeleteAll();
        Commit();
        C.RunModal();
        Error('rows=%1 seen=%2', N, Seen);
    end;

    // Refused (an edit of the row): stays last, so the refusal marks no other test.
    [Test]
    [HandlerFunctions('TextPage')]
    procedure VarSave_Edit_VarRun()
    var
        A: Report "NB Text";
        B: Report "NB Text";
    begin
        Clear(Seen);
        Log.Reset();
        Options.Reset();
        Options.SetRange("Object Type", Options."Object Type"::Report);
        Options.SetRange("Object ID", Report::"NB Text");
        Options.DeleteAll();
        Commit();
        Mode := 0;
        A.RunModal();
        Commit();
        Log.Reset();
        Options.FindFirst();
        Options."Public Visible" := true;
        Options.Modify();
        Commit();
        Mode := 1;
        B.RunModal();
        Error('rows=%1 seen=%2 ran=%3', Options.Count(), Seen, Log.Get());
    end;

    [RequestPageHandler]
    procedure TextPage(var RequestPage: TestRequestPage "NB Text")
    begin
        case Mode of
            0, 2:
                begin
                    RequestPage.T.SetValue('ABC');
                    RequestPage.Row.SetFilter(Code, 'F');
                end;
            1:
                Seen += RequestPage.T.Value() + ';' + RequestPage.Row.GetFilter(Code);
        end;
        if Mode = 2 then
            RequestPage.Cancel().Invoke()
        else
            RequestPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure IntPage(var RequestPage: TestRequestPage "NB Int")
    begin
        case Mode of
            0, 2:
                begin
                    RequestPage.T.SetValue('ABC');
                    RequestPage.N.SetValue(7);
                end;
            1:
                Seen += RequestPage.T.Value() + ';' + RequestPage.N.Value();
        end;
        if Mode = 2 then
            RequestPage.Cancel().Invoke()
        else
            RequestPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ExtIntPage(var RequestPage: TestRequestPage "NB Ext Int")
    begin
        case Mode of
            0, 2:
                begin
                    RequestPage.T.SetValue('ABC');
                    RequestPage.ExtN.SetValue(7);
                end;
            1:
                Seen += RequestPage.T.Value() + ';' + RequestPage.ExtN.Value();
        end;
        if Mode = 2 then
            RequestPage.Cancel().Invoke()
        else
            RequestPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ExtChangingPage(var RequestPage: TestRequestPage "NB Ext Changing")
    begin
        case Mode of
            0, 2:
                begin
                    RequestPage.T.SetValue('ABC');
                    RequestPage.ExtT.SetValue('EXT');
                end;
            1:
                Seen += RequestPage.T.Value() + ';' + RequestPage.ExtT.Value();
        end;
        if Mode = 2 then
            RequestPage.Cancel().Invoke()
        else
            RequestPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure FilterPage(var RequestPage: TestRequestPage "NB Filter Only")
    begin
        case Mode of
            0, 2:
                begin
                    RequestPage.Row.SetFilter(Code, 'F');
                end;
            1:
                Seen += RequestPage.Row.GetFilter(Code);
        end;
        if Mode = 2 then
            RequestPage.Cancel().Invoke()
        else
            RequestPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure NoActionPage(var RequestPage: TestRequestPage "NB Text")
    begin
        RequestPage.T.SetValue('ABC');
    end;

    [RequestPageHandler]
    procedure FailPage(var RequestPage: TestRequestPage "NB Fail")
    begin
        if Mode = 1 then begin
            Seen += RequestPage.T.Value();
            RequestPage.Cancel().Invoke();
            exit;
        end;
        RequestPage.T.SetValue('ABC');
        RequestPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure XmlPage(var RequestPage: TestRequestPage "NB Layout")
    begin
        if Mode = 0 then begin
            RequestPage.T.SetValue('ABC');
            RequestPage.SaveAsXml('nb.xml', 'nbdata.xml');
        end else begin
            Seen += RequestPage.T.Value() + ';';
            RequestPage.Cancel().Invoke();
        end;
    end;

    [RequestPageHandler]
    procedure PdfPage(var RequestPage: TestRequestPage "NB Layout")
    begin
        if Mode = 0 then begin
            RequestPage.T.SetValue('ABC');
            RequestPage.SaveAsPdf('nb.pdf');
        end else begin
            Seen += RequestPage.T.Value() + ';';
            RequestPage.Cancel().Invoke();
        end;
    end;
}
