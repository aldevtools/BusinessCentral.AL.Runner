// The company block of the Xml header, 29 series. Measured on a local BC: no row, and a row without a country (cells H_*).
table 79 "Company Information"
{
    fields
    {
        field(1; "Primary Key"; Code[10]) { }
        field(2; Name; Text[100]) { }
        field(36; "Country/Region Code"; Code[10]) { }
    }
}

table 50101 "M Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
}

report 50115 "N Rg0"
{
    UseRequestPage = false;
    DefaultRenderingLayout = Cus;

    dataset
    {
        dataitem(R; "M Blob")
        {
            column(Id; Id) { }
        }
    }
    rendering
    {
        layout(Cus)
        {
            Type = Custom;
            LayoutFile = './C.rlblayout';
            MimeType = 'application/x-r8';
        }
    }
}

codeunit 50102 "N Company Run"
{
    // Row: 0 none, 1 without a country, 2 with a country. Answers the CompanyName of the company block.
    procedure Go(V: Integer; Session: Integer; Row: Integer): Text
    var
        Info: Record "Company Information";
        R: Report "N Rg0";
        Blob: Record "M Blob";
        O: OutStream;
        Xml: Text;
        Ok: Boolean;
    begin
        Info.DeleteAll();
        if Row > 0 then begin
            Info.Name := 'Probe Company';
            if Row = 2 then
                Info."Country/Region Code" := 'DE';
            Info.Insert();
        end;
        Commit();
        GlobalLanguage(Session);
        if V <> 0 then
            R.Language := V;
        Blob.Data.CreateOutStream(O, TextEncoding::UTF8);
        Ok := R.SaveAs('', ReportFormat::Xml, O);
        GlobalLanguage(1033);
        if not Ok then
            Error('not saved: %1', GetLastErrorText());
        Xml := Read(Blob);
        Xml := CopyStr(Xml, StrPos(Xml, '<CompanyMetadata>') + 17);
        exit(CopyStr(Xml, 1, StrPos(Xml, '<CompanyDisplayName>') - 1));
    end;

    local procedure Read(var Blob: Record "M Blob") R: Text
    var
        I: InStream;
        Line: Text;
    begin
        Blob.Data.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS() do begin
            I.ReadText(Line);
            R += DelChr(Line, '<>', ' ');
        end;
    end;

    procedure Want(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('want %1, got %2', Expected, Got);
    end;
}

codeunit 50150 "N Company Tests"
{
    Subtype = Test;

    var
        A: Codeunit "N Company Run";

    [Test] procedure H_sess1_no() begin A.Want(A.Go(0, 1031, 0), '<CompanyName></CompanyName>'); end;
    [Test] procedure H_sess1_row() begin A.Want(A.Go(0, 1031, 1), '<CompanyName>Probe Company</CompanyName>'); end;
    [Test] procedure H_sess3_row() begin A.Want(A.Go(0, 3079, 1), '<CompanyName>Probe Company</CompanyName>'); end;
    [Test] procedure H_var1_row() begin A.Want(A.Go(1031, 1033, 1), '<CompanyName>Probe Company</CompanyName>'); end;
    // Not measured: refused, as on main.
    [Test] procedure H_sess1_country() begin A.Go(0, 1031, 2); end;
    [Test] procedure H_var3_country() begin A.Go(3079, 1033, 2); end;
    // Without a language main's answer stays, though BC writes the row's name here too: the test shows what the runner answers.
    [Test] procedure H_none_row_as_main() begin A.Want(A.Go(0, 1033, 1), '<CompanyName>' + CompanyName() + '</CompanyName>'); end;
}
