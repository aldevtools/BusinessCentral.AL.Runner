codeunit 72110 "N10580 Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "N10580 Log";
        DL: Codeunit "N10580 Dep Log";

    local procedure Seed()
    var
        Row: Record "N10580 Row";
        DepRow: Record "N10580 Dep Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        DepRow.DeleteAll();
        DepRow.Id := 1;
        DepRow.Insert();
        Commit();
        L.Take();
        DL.Take();
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    [Test]
    [HandlerFunctions('CrossHandler')]
    procedure CrossApp_StaticRunModal()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Dep Base", true);
    end;

    [Test]
    [HandlerFunctions('CrossHandler')]
    procedure CrossApp_RunRequestPage()
    begin
        Seed();
        Report.RunRequestPage(Report::"N10580 Dep Base");
    end;

    [Test]
    procedure CrossApp_Execute_NoPage()
    begin
        Seed();
        Report.Execute(Report::"N10580 Dep Base", '<?xml version="1.0" standalone="yes"?><ReportParameters name="N10580 Dep Base" id="' + Format(Report::"N10580 Dep Base") + '"><Options></Options><DataItems></DataItems></ReportParameters>');
    end;

    [Test]
    [HandlerFunctions('TwoAppsHandler')]
    procedure TwoExtensionApps_StaticRunModal_IdsRiseAlongThePath()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Dep Base Two", true);
        Check('base open;ext two open;ext of two open;base pre;ext two pre;ext of two pre;', DL.Take());
    end;

    [Test]
    [HandlerFunctions('PartnerHandler')]
    procedure Partner_SubscriberSetsExtensionVariable_TestRequestPage()
    var
        Rep: Report "N10580 Dep Base Partner";
        Pub: Codeunit "N10580 Dep Publisher";
    begin
        Seed();
        Pub.Raise(Rep);
        Rep.RunModal();
        Check('base open;partner open from subscriber;partner before;base close;partner close;base pre;', DL.Take());
    end;

    [Test]
    [HandlerFunctions('SameHandler')]
    procedure SameApp_BodyWritesVariable_StaticRunModal()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Same", true);
        Check('base open;ext open note= flag=Yes;base close;ext close;base pre;ext pre note=closed;', L.Take());
    end;

    [Test]
    procedure SameApp_Execute_NoPage()
    begin
        Seed();
        Report.Execute(Report::"N10580 Same", '<?xml version="1.0" standalone="yes"?><ReportParameters name="N10580 Same" id="' + Format(Report::"N10580 Same") + '"><Options></Options><DataItems></DataItems></ReportParameters>');
        Check('base open;ext open note= flag=Yes;base close;ext close;base pre;ext pre note=closed;', L.Take());
    end;

    [Test]
    [HandlerFunctions('CrossHandler')]
    procedure CrossApp_VariableRunModal_ExtProcedureFirst()
    var
        Rep: Report "N10580 Dep Base";
    begin
        Seed();
        Rep.SetNote('x');
        Rep.RunModal();
        Check('base open;ext open note=x flag=Yes;ext after;base close;ext close note=x;base pre;ext pre note=x;', DL.Take());
    end;

    [Test]
    [HandlerFunctions('SameHandler')]
    procedure SameApp_VariableRunModal_ExtProcedureFirst()
    var
        Rep: Report "N10580 Same";
    begin
        Seed();
        Rep.SetNote('x');
        Rep.RunModal();
        Check('base open;ext open note=X flag=Yes;base close;ext close;base pre;ext pre note=closed;', L.Take());
    end;

    [RequestPageHandler]
    procedure CrossHandler(var RP: TestRequestPage "N10580 Dep Base")
    begin
        RP.F1.SetValue(true);
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure PartnerHandler(var RP: TestRequestPage "N10580 Dep Base Partner")
    begin
        RP.F1.SetValue(true);
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TwoAppsHandler(var RP: TestRequestPage "N10580 Dep Base Two")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure SameHandler(var RP: TestRequestPage "N10580 Same")
    begin
        RP.OK().Invoke();
    end;
}

// The tests of shapes without a case of their own: some are still refused, so all sit apart from the codeunits above and no
// served test there follows a refusal.
codeunit 72115 "N10580 Refusals"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "N10580 Log";
        DL: Codeunit "N10580 Dep Log";

    local procedure Seed()
    var
        Row: Record "N10580 Row";
        DepRow: Record "N10580 Dep Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        DepRow.DeleteAll();
        DepRow.Id := 1;
        DepRow.Insert();
        Commit();
        L.Take();
        DL.Take();
    end;

    [Test]
    [HandlerFunctions('CrossHandler')]
    procedure CrossApp_VariableRun()
    var
        Rep: Report "N10580 Dep Base";
    begin
        Seed();
        Rep.Run();
    end;

    [Test]
    [HandlerFunctions('ThreeHandler')]
    procedure TwoExtensionApps_StaticRunModal_IdAgainstThePath()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Dep Base Three", true);
    end;

    [Test]
    [HandlerFunctions('SameHandler')]
    procedure SameApp_VariableRun()
    var
        Rep: Report "N10580 Same";
    begin
        Seed();
        Rep.Run();
    end;

    [Test]
    procedure SameApp_SaveAs_WithParameters()
    var
        Rec: RecordRef;
        Xml: Text;
    begin
        Seed();
        Rec.Open(Database::"N10580 Row");
        Report.SaveAs(Report::"N10580 Same", '<?xml version="1.0" standalone="yes"?><ReportParameters name="N10580 Same" id="' + Format(Report::"N10580 Same") + '"><Options></Options><DataItems></DataItems></ReportParameters>', ReportFormat::Xml, Xml, Rec);
    end;

    [Test]
    [HandlerFunctions('KindHandler')]
    procedure Kind_OnAfterGetCurrRecordOfExtensionRequestPage()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Kind", true);
    end;

    [Test]
    [HandlerFunctions('SavedHandler')]
    procedure SaveValues_ExtensionWithTrigger()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Saved", true);
    end;

    [RequestPageHandler]
    procedure CrossHandler(var RP: TestRequestPage "N10580 Dep Base")
    begin
        RP.F1.SetValue(true);
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure KindHandler(var RP: TestRequestPage "N10580 Kind")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ThreeHandler(var RP: TestRequestPage "N10580 Dep Base Three")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure SameHandler(var RP: TestRequestPage "N10580 Same")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure SavedHandler(var RP: TestRequestPage "N10580 Saved")
    begin
        RP.OK().Invoke();
    end;
}
