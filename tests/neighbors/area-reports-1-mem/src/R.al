table 50960 "AR1M Row"
{
    fields { field(1; No; Integer) { } }
    keys { key(PK; No) { } }
}

report 50961 "AR1M Word"
{
    DefaultRenderingLayout = W;
    dataset { dataitem(Row; "AR1M Row") { column(No; No) { } } }
    rendering { layout(W) { Type = Word; LayoutFile = 'W.docx'; } }
}

codeunit 50962 "AR1M Files"
{
    // The start of the runtime's placeholder Html page (report_placeholder outside_format) and one byte more.
    procedure HtmlHead(): Text
    var
        Lf: Text[1];
    begin
        Lf[1] := 10;
        exit('<!DOCTYPE html>' + Lf + '<html><head><meta charset="utf-8"><title></title>x');
    end;

    procedure WriteText(Name: Text; T: Text)
    var
        F: File;
        OutS: OutStream;
    begin
        F.Create(Name, TextEncoding::UTF8);
        F.CreateOutStream(OutS);
        OutS.WriteText(T);
        F.Close();
    end;

    procedure ReadText(Name: Text) T: Text
    var
        F: File;
        InS: InStream;
    begin
        if not F.Open(Name, TextEncoding::UTF8) then
            Error('no file %1', Name);
        F.CreateInStream(InS);
        InS.Read(T);
        F.Close();
    end;

    procedure SaveHtml(Name: Text)
    var
        F: File;
        OutS: OutStream;
        R: Record "AR1M Row";
    begin
        if R.IsEmpty() then begin
            R.No := 1;
            R.Insert();
        end;
        F.Create(Name);
        F.CreateOutStream(OutS);
        Report.SaveAs(Report::"AR1M Word", '', ReportFormat::Html, OutS);
        F.Close();
    end;

    // Creates a workbook file and leaves its writer open: the file's content is never produced.
    procedure OpenWorkbook(Name: Text)
    var
        W: DotNet AR1MWorkbookWriter;
    begin
        W := W.Create(Name);
    end;
}

dotnet
{
    assembly("Microsoft.Dynamics.Nav.OpenXml")
    {
        type("Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorkbookWriter"; AR1MWorkbookWriter) { }
    }
}
