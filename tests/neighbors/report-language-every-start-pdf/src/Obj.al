// A Pdf in session 1031 of a report without labels. On the 29 series the header has a company block, on the 28 series none.
report 50100 "N Pdf"
{
    UseRequestPage = false;
    DefaultRenderingLayout = Rdlc;

    dataset
    {
        dataitem(R; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(Number; Number) { }
        }
    }
    requestpage
    {
        trigger OnOpenPage()
        begin
            if Do1.GetPre() <> 0 then
                CurrReport.Language := Do1.GetPre();
        end;
    }
    rendering
    {
        layout(Rdlc)
        {
            Type = RDLC;
            LayoutFile = './N.rdlc';
        }
    }

    trigger OnPreReport()
    begin
        if Do1.GetGlobal() <> 0 then
            GlobalLanguage(Do1.GetGlobal());
        if Do1.GetPre() <> 0 then
            CurrReport.Language := Do1.GetPre();
        if Do1.GetRegion() = 'fail' then
            Error('stopped by the test');
        if Do1.GetRegion() <> '' then
            CurrReport.FormatRegion := Do1.GetRegion();
    end;

    procedure SetLang(N: Integer)
    begin
        CurrReport.Language := N;
    end;

    var
        Do1: Codeunit "N Do";
}

codeunit 50101 "N Do"
{
    SingleInstance = true;

    var
        Pre: Integer;
        Global: Integer;
        Region: Text;
        Static: Boolean;

    procedure SetStatic(S: Boolean)
    begin
        Static := S;
    end;

    procedure GetStatic(): Boolean
    begin
        exit(Static);
    end;

    procedure Set(P: Integer; G: Integer; R: Text)
    begin
        Pre := P;
        Global := G;
        Region := R;
    end;

    procedure GetPre(): Integer
    begin
        exit(Pre);
    end;

    procedure GetGlobal(): Integer
    begin
        exit(Global);
    end;

    procedure GetRegion(): Text
    begin
        exit(Region);
    end;
}

report 50105 "N Outer"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(R; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(Number; Number) { }
        }
    }

    trigger OnPreReport()
    var
        R1: Report "N Pdf";
        Blob: Codeunit "N Blob";
        Do1: Codeunit "N Do";
        O: OutStream;
        Ok: Boolean;
    begin
        GlobalLanguage(1031);
        Blob.Out(O);
        if Do1.GetStatic() then
            Ok := Report.SaveAs(Report::"N Pdf", '', ReportFormat::Pdf, O)
        else
            Ok := R1.SaveAs('', ReportFormat::Pdf, O);
        if not Ok then
            Error('SaveAs failed: %1', GetLastErrorText());
    end;
}

codeunit 50102 "N Run"
{
    // Passes when the SaveAs answers. Held: the language the report's own procedure sets before the SaveAs.
    procedure Go(Format: ReportFormat; Session: Integer; Held: Integer; Pre: Integer; Global: Integer; Region: Text; Static: Boolean)
    var
        R1: Report "N Pdf";
        Blob: Codeunit "N Blob";
        Do1: Codeunit "N Do";
        O: OutStream;
        Ok: Boolean;
    begin
        SetRow();
        GlobalLanguage(Session);
        Do1.Set(Pre, Global, Region);
        Blob.Out(O);
        if Static then
            Ok := Report.SaveAs(Report::"N Pdf", '', Format, O)
        else begin
            if Held <> 0 then
                R1.SetLang(Held);
            Ok := R1.SaveAs('', Format, O);
        end;
        GlobalLanguage(1033);
        if not Ok then
            Error('SaveAs failed: %1', GetLastErrorText());
    end;

    // Session 1031: the variable holds 2057 from the request page of an earlier RunRequestPage, then saves as Pdf.
    procedure HeldFromSaveAs()
    var
        R1: Report "N Pdf";
        Blob: Codeunit "N Blob";
        Do1: Codeunit "N Do";
        O: OutStream;
        Ok: Boolean;
    begin
        SetRow();
        GlobalLanguage(1031);
        Do1.Set(2057, 0, '');
        R1.RunRequestPage();
        Do1.Set(0, 0, '');
        Blob.Out(O);
        Ok := R1.SaveAs('', ReportFormat::Pdf, O);
        GlobalLanguage(1033);
        if not Ok then
            Error('SaveAs failed: %1', GetLastErrorText());
    end;

    // A SaveAs as Pdf in session 1031 inside the SaveAs of a variable with Language 1033.
    procedure InsideRun1033(Static: Boolean)
    var
        Outer: Report "N Outer";
        Blob: Codeunit "N Blob";
        Do1: Codeunit "N Do";
        O: OutStream;
    begin
        SetRow();
        GlobalLanguage(1033);
        Do1.Set(0, 0, '');
        Do1.SetStatic(Static);
        Blob.Out(O);
        Outer.Language := 1033;
        Outer.SaveAs('', ReportFormat::Xml, O);
        GlobalLanguage(1033);
    end;

    local procedure SetRow()
    var
        Info: Record "Company Information";
    begin
        Info.DeleteAll();
        Info.Name := 'Probe Company';
        Info.Insert();
        Commit();
    end;
}

table 50103 "N Stream"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
}

codeunit 50104 "N Blob"
{
    var
        Rec: Record "N Stream";

    procedure Out(var O: OutStream)
    begin
        Rec.Data.CreateOutStream(O);
    end;
}
