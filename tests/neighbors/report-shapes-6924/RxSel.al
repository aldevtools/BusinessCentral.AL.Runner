// The evaluation count of a column's AutoFormatExpression follows the layout that renders the save, however it is selected:
// a Report Layout Selection row, a Tenant Report Layout Selection row, a design-time selection of a declared layout or of a
// user's Word layout (al-runner 6924). BC 28.5.
report 98766 "RX Cnt Sel Rdlc"
{
    UsageCategory = None;
    DefaultRenderingLayout = R;

    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));

            column(ColA; Log.Src()) { AutoFormatType = 1; AutoFormatExpression = Log.Fmt(); }
        }
    }

    rendering
    {
        layout(R) { Type = RDLC; LayoutFile = './reports/html-email-body/RxCnt.rdl'; }
        layout(W) { Type = Word; LayoutFile = './reports/html-email-body/RXAfpOrder.docx'; }
        layout(U) { Type = Word; LayoutFile = './reports/html-email-body/RxSelUser.docx'; }
    }

    var
        Log: Codeunit "RX Cnt Log";
}

report 98767 "RX Cnt Sel Word"
{
    UsageCategory = None;
    DefaultRenderingLayout = W;

    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));

            column(ColA; Log.Src()) { AutoFormatType = 1; AutoFormatExpression = Log.Fmt(); }
        }
    }

    rendering
    {
        layout(R) { Type = RDLC; LayoutFile = './reports/html-email-body/RxCnt.rdl'; }
        layout(W) { Type = Word; LayoutFile = './reports/html-email-body/RXAfpOrder.docx'; }
        layout(U) { Type = Word; LayoutFile = './reports/html-email-body/RxSelUser.docx'; }
    }

    var
        Log: Codeunit "RX Cnt Log";
}

codeunit 98768 "RX Cnt Selection Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "RX Cnt Log";
        Assert: Codeunit "RX AFP Assert";

    local procedure Seed(Id: Integer; Mode: Text)
    var
        Company: Record "Report Layout Selection";
        Tenant: Record "Tenant Report Layout Selection";
        UserLayout: Record "Tenant Report Layout";
        Design: Codeunit "Design-time Report Selection";
        App: ModuleInfo;
        Other: Text[250];
    begin
        Design.SetSelectedLayout('');
        Company.SetFilter("Report ID", '%1|%2', 98766, 98767);
        Company.DeleteAll();
        Tenant.SetFilter("Report ID", '%1|%2', 98766, 98767);
        Tenant.DeleteAll();
        UserLayout.SetFilter("Report ID", '%1|%2', 98766, 98767);
        UserLayout.DeleteAll();
        NavApp.GetCurrentModuleInfo(App);
        if Id = 98766 then
            Other := 'W'
        else
            Other := 'R';
        case Mode of
            'COWORD', 'CORDLC':
                begin
                    Company.Init();
                    Company."Report ID" := Id;
                    Company."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(Company."Company Name"));
                    if Mode = 'COWORD' then
                        Company.Type := Company.Type::"Word (built-in)"
                    else
                        Company.Type := Company.Type::"RDLC (built-in)";
                    Company.Insert();
                end;
            'TENANT':
                begin
                    Tenant.Init();
                    Tenant."Report ID" := Id;
                    Tenant."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(Tenant."Company Name"));
                    Tenant."Layout Name" := Other;
                    Tenant."App ID" := App.Id();
                    Tenant.Insert();
                end;
            'USER':
                CopyUserLayout(Id);
        end;
        Commit();
        if Mode = 'DECL' then
            Design.SetSelectedLayout(Other);
        if Mode = 'USER' then
            Design.SetSelectedLayout('U1');
        ClearLastError();
        Log.Reset('');
    end;

    local procedure CopyUserLayout(Id: Integer)
    var
        List: Record "Report Layout List";
        UserLayout: Record "Tenant Report Layout";
        Blob: Record "RX Cnt Blob" temporary;
        O: OutStream;
        I: InStream;
    begin
        List.SetRange("Report ID", Id);
        List.SetRange(Name, 'U');
        List.FindFirst();
        Blob.Data.CreateOutStream(O);
        List.Layout.ExportStream(O);
        Blob.Data.CreateInStream(I);
        UserLayout.Init();
        UserLayout."Report ID" := Id;
        UserLayout.Name := 'U1';
        UserLayout."Layout Format" := UserLayout."Layout Format"::Word;
        UserLayout.Layout.ImportStream(I, 'U1');
        UserLayout.Insert();
    end;

    local procedure Check(Id: Integer; F: ReportFormat; Mode: Text; Expected: Text)
    var
        Blob: Record "RX Cnt Blob" temporary;
        Design: Codeunit "Design-time Report Selection";
        O: OutStream;
        Ok: Boolean;
    begin
        Seed(Id, Mode);
        Blob.Data.CreateOutStream(O);
        Ok := Report.SaveAs(Id, '', F, O);
        Design.SetSelectedLayout('');
        Assert.IsTrue(Ok, GetLastErrorText());
        Assert.AreEqual(Expected, Log.Get(), 'calls');
    end;

    local procedure CheckPage(Id: Integer; Mode: Text; Expected: Text)
    var
        Design: Codeunit "Design-time Report Selection";
    begin
        Seed(Id, Mode);
        Report.Run(Id, true);
        Design.SetSelectedLayout('');
        Assert.AreEqual(Expected, Log.Get(), 'calls');
    end;

    local procedure Once(): Text
    begin
        exit('src;fmt;src;fmt;');
    end;

    local procedure Twice(): Text
    begin
        exit('src;fmt;fmt;src;fmt;fmt;');
    end;

    [Test]
    procedure Rdlc_NONE_Pdf()
    begin
        Check(98766, ReportFormat::Pdf, 'NONE', Twice());
    end;

    [Test]
    [HandlerFunctions('HRdlc')]
    procedure Rdlc_NONE_RequestPdf()
    begin
        CheckPage(98766, 'NONE', Twice());
    end;

    [Test]
    procedure Rdlc_COWORD_Pdf()
    begin
        Check(98766, ReportFormat::Pdf, 'COWORD', Once());
    end;

    [Test]
    [HandlerFunctions('HRdlc')]
    procedure Rdlc_COWORD_RequestPdf()
    begin
        CheckPage(98766, 'COWORD', Once());
    end;

    [Test]
    procedure Rdlc_COWORD_Html()
    begin
        Check(98766, ReportFormat::Html, 'COWORD', Once());
    end;

    [Test]
    procedure Rdlc_CORDLC_Pdf()
    begin
        Check(98766, ReportFormat::Pdf, 'CORDLC', Twice());
    end;

    [Test]
    [HandlerFunctions('HRdlc')]
    procedure Rdlc_CORDLC_RequestPdf()
    begin
        CheckPage(98766, 'CORDLC', Twice());
    end;

    [Test]
    procedure Rdlc_TENANT_Pdf()
    begin
        Check(98766, ReportFormat::Pdf, 'TENANT', Once());
    end;

    [Test]
    [HandlerFunctions('HRdlc')]
    procedure Rdlc_TENANT_RequestPdf()
    begin
        CheckPage(98766, 'TENANT', Once());
    end;

    [Test]
    procedure Rdlc_TENANT_Html()
    begin
        Check(98766, ReportFormat::Html, 'TENANT', Once());
    end;

    [Test]
    procedure Rdlc_DECL_Pdf()
    begin
        Check(98766, ReportFormat::Pdf, 'DECL', Once());
    end;

    [Test]
    [HandlerFunctions('HRdlc')]
    procedure Rdlc_DECL_RequestPdf()
    begin
        CheckPage(98766, 'DECL', Once());
    end;

    [Test]
    procedure Rdlc_DECL_Html()
    begin
        Check(98766, ReportFormat::Html, 'DECL', Once());
    end;

    [Test]
    procedure Rdlc_USER_Pdf()
    begin
        Check(98766, ReportFormat::Pdf, 'USER', Once());
    end;

    [Test]
    [HandlerFunctions('HRdlc')]
    procedure Rdlc_USER_RequestPdf()
    begin
        CheckPage(98766, 'USER', Once());
    end;

    [Test]
    procedure Rdlc_USER_Html()
    begin
        Check(98766, ReportFormat::Html, 'USER', Once());
    end;

    [Test]
    procedure Word_NONE_Pdf()
    begin
        Check(98767, ReportFormat::Pdf, 'NONE', Once());
    end;

    [Test]
    [HandlerFunctions('HWord')]
    procedure Word_NONE_RequestPdf()
    begin
        CheckPage(98767, 'NONE', Once());
    end;

    [Test]
    procedure Word_NONE_Html()
    begin
        Check(98767, ReportFormat::Html, 'NONE', Once());
    end;

    [Test]
    procedure Word_COWORD_Pdf()
    begin
        Check(98767, ReportFormat::Pdf, 'COWORD', Once());
    end;

    [Test]
    [HandlerFunctions('HWord')]
    procedure Word_COWORD_RequestPdf()
    begin
        CheckPage(98767, 'COWORD', Once());
    end;

    [Test]
    procedure Word_COWORD_Html()
    begin
        Check(98767, ReportFormat::Html, 'COWORD', Once());
    end;

    [Test]
    procedure Word_CORDLC_Pdf()
    begin
        Check(98767, ReportFormat::Pdf, 'CORDLC', Twice());
    end;

    [Test]
    [HandlerFunctions('HWord')]
    procedure Word_CORDLC_RequestPdf()
    begin
        CheckPage(98767, 'CORDLC', Twice());
    end;

    [Test]
    procedure Word_TENANT_Pdf()
    begin
        Check(98767, ReportFormat::Pdf, 'TENANT', Twice());
    end;

    [Test]
    [HandlerFunctions('HWord')]
    procedure Word_TENANT_RequestPdf()
    begin
        CheckPage(98767, 'TENANT', Twice());
    end;

    [Test]
    procedure Word_DECL_Pdf()
    begin
        Check(98767, ReportFormat::Pdf, 'DECL', Twice());
    end;

    [Test]
    [HandlerFunctions('HWord')]
    procedure Word_DECL_RequestPdf()
    begin
        CheckPage(98767, 'DECL', Twice());
    end;

    [Test]
    procedure Word_USER_Pdf()
    begin
        Check(98767, ReportFormat::Pdf, 'USER', Once());
    end;

    [Test]
    [HandlerFunctions('HWord')]
    procedure Word_USER_RequestPdf()
    begin
        CheckPage(98767, 'USER', Once());
    end;

    [Test]
    procedure Word_USER_Html()
    begin
        Check(98767, ReportFormat::Html, 'USER', Once());
    end;

    [RequestPageHandler]
    procedure HRdlc(var P: TestRequestPage "RX Cnt Sel Rdlc")
    begin
        P.SaveAsPdf(TemporaryPath() + 's.pdf');
    end;

    [RequestPageHandler]
    procedure HWord(var P: TestRequestPage "RX Cnt Sel Word")
    begin
        P.SaveAsPdf(TemporaryPath() + 's.pdf');
    end;
}
