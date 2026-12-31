// A report caption that cannot be read (Translations/S.de-DE.xlf is not XLIFF) in a SaveAs that main refused.
table 79 "Company Information"
{
    fields
    {
        field(1; "Primary Key"; Code[10]) { }
        field(2; Name; Text[100]) { }
        field(36; "Country/Region Code"; Code[10]) { }
    }
}

table 50101 "U Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
}

report 50100 "U Rep"
{
    Caption = 'U Report';
    UseRequestPage = false;
    DefaultRenderingLayout = Cus;

    dataset
    {
        dataitem(R; "U Blob")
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

codeunit 50103 "U Run"
{
    procedure Save(Session: Integer)
    var
        Rep: Report "U Rep";
        Blob: Record "U Blob";
        Info: Record "Company Information";
        O: OutStream;
        Ok: Boolean;
    begin
        Info.DeleteAll();
        Commit();
        GlobalLanguage(Session);
        Blob.Data.CreateOutStream(O, TextEncoding::UTF8);
        Ok := Rep.SaveAs('', ReportFormat::Xml, O);
        GlobalLanguage(1033);
        if not Ok then
            Error('not saved: %1', GetLastErrorText());
    end;
}

codeunit 50102 "U Tests"
{
    Subtype = Test;

    // Control: en-US reads no German translation file.
    [Test]
    procedure Control_Session1033()
    var
        Run: Codeunit "U Run";
    begin
        Run.Save(1033);
    end;

    // Session 1031: main refused the start; the unreadable report caption refuses it too.
    [Test]
    procedure BadCaption_Session1031()
    var
        Run: Codeunit "U Run";
    begin
        Run.Save(1031);
    end;
}
