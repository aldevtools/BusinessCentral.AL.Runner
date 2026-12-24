// A company row that selects a layout kind the report does not declare, while "Design-time Report Selection" holds a layout name:
// BC follows the held name and does not read the row (al-runner 6924). Each expected value is a BC 28.5 cell of the standalone
// apps "HR Held selection over row" and "HR Held user layout over row".
report 98774 "RX Held Word"
{
    UsageCategory = None;
    DefaultRenderingLayout = W;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));

            column(RowTxt; Number) { }
        }
    }

    rendering
    {
        layout(W) { Type = Word; LayoutFile = './reports/html-email-body/RXAfpOrder.docx'; }
    }
}

codeunit 98775 "RX Held Row Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Blob: Record "RX Cnt Blob" temporary;
        Assert: Codeunit "RX AFP Assert";
        Design: Codeunit "Design-time Report Selection";

    [Test]
    procedure NothingHeld_Html()
    begin
        Seed('');
        Assert.IsTrue(not Save(ReportFormat::Html), 'saved');
        Assert.AreEqual('Report 98774 does not have a layout of type Rdlc.', GetLastErrorText(), 'text');
        Assert.AreEqual('ReportNoLayout', GetLastErrorCode(), 'code');
        Assert.IsTrue(not Blob.Data.HasValue(), 'bytes');
    end;

    [Test]
    procedure DeclaredHeld_Html()
    begin
        Seed('W');
        Assert.IsTrue(Save(ReportFormat::Html), GetLastErrorText());
        Assert.IsTrue(Blob.Data.HasValue(), 'no bytes');
        Assert.AreEqual('', Design.GetSelectedLayout(), 'held');
    end;

    [Test]
    procedure UserLayoutHeld_Html()
    begin
        Seed('U1');
        Assert.IsTrue(Save(ReportFormat::Html), GetLastErrorText());
        Assert.IsTrue(Blob.Data.HasValue(), 'no bytes');
        Assert.AreEqual('', Design.GetSelectedLayout(), 'held');
    end;

    [Test]
    procedure UnknownNameHeld_Html()
    begin
        Seed('NOPE');
        Assert.IsTrue(not Save(ReportFormat::Html), 'saved');
        Assert.AreEqual('ReportNoLayout', GetLastErrorCode(), 'code');
        Assert.AreEqual('', Design.GetSelectedLayout(), 'held');
    end;

    [Test]
    procedure DeclaredHeld_Xml()
    begin
        Seed('W');
        Assert.IsTrue(Save(ReportFormat::Xml), GetLastErrorText());
        Assert.AreEqual('W', Design.GetSelectedLayout(), 'held');
        Design.SetSelectedLayout('');
    end;

    [Test]
    procedure DeclaredHeld_Run_NoPage()
    begin
        Seed('W');
        Report.Run(98774, false);
        Design.SetSelectedLayout('');
    end;

    local procedure Save(F: ReportFormat): Boolean
    var
        O: OutStream;
    begin
        Blob.Data.CreateOutStream(O);
        exit(Report.SaveAs(98774, '', F, O));
    end;

    local procedure Seed(Held: Text[250])
    var
        Company: Record "Report Layout Selection";
        UserLayout: Record "Tenant Report Layout";
        NullId: Guid;
    begin
        Clear(Blob);
        Design.SetSelectedLayout('');
        Company.SetRange("Report ID", 98774);
        Company.DeleteAll();
        UserLayout.SetRange("Report ID", 98774);
        UserLayout.DeleteAll();
        Company.Init();
        Company."Report ID" := 98774;
        Company."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(Company."Company Name"));
        Company.Type := Company.Type::"RDLC (built-in)";
        Company.Insert();
        if Held = 'U1' then
            AddUserLayout();
        Commit();
        if Held <> '' then
            Design.SetSelectedLayout(Held, NullId);
        ClearLastError();
    end;

    // A user-defined Word layout: a copy of the declared one.
    local procedure AddUserLayout()
    var
        List: Record "Report Layout List";
        UserLayout: Record "Tenant Report Layout";
        Copy: Record "RX Cnt Blob" temporary;
        O: OutStream;
        I: InStream;
    begin
        List.SetRange("Report ID", 98774);
        List.SetRange(Name, 'W');
        List.FindFirst();
        Copy.Data.CreateOutStream(O);
        List.Layout.ExportStream(O);
        Copy.Data.CreateInStream(I);
        UserLayout.Init();
        UserLayout."Report ID" := 98774;
        UserLayout.Name := 'U1';
        UserLayout."Layout Format" := UserLayout."Layout Format"::Word;
        UserLayout.Layout.ImportStream(I, 'U1');
        UserLayout.Insert();
    end;
}
