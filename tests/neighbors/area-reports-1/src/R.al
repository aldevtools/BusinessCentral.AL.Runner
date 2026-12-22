table 50990 "AR1 Row"
{
    fields { field(1; No; Integer) { } }
    keys { key(PK; No) { } }
}

table 50991 "AR1 Buffer"
{
    TableType = Temporary;
    fields
    {
        field(1; PK; Integer) { }
        field(2; Content; Blob) { }
    }
    keys { key(PK; PK) { } }
}

// One data item and DefaultRenderingLayout: the Html save gives a rendered text.
report 50992 "AR1 Word"
{
    DefaultRenderingLayout = W;
    dataset { dataitem(Row; "AR1 Row") { column(No; No) { } } }
    rendering { layout(W) { Type = Word; LayoutFile = 'W.docx'; } }
}

codeunit 50993 "AR1 Files"
{
    // The start of the runtime's placeholder Html page (report_placeholder outside_format) and one byte more.
    procedure HtmlHead(): Text
    var
        Lf: Text[1];
    begin
        Lf[1] := 10;
        exit('<!DOCTYPE html>' + Lf + '<html><head><meta charset="utf-8"><title></title>x');
    end;

    // The runtime's whole placeholder Html page (al_builtins placeholder_output HTML), byte for byte.
    procedure HtmlImage(): Text
    var
        Lf: Text[1];
    begin
        Lf[1] := 10;
        exit('<!DOCTYPE html>' + Lf + '<html><head><meta charset="utf-8"><title></title></head><body></body></html>' + Lf);
    end;

    // HtmlHead() and 60 more characters (126): longer than the placeholder page, so a write over a placeholder from its first
    // byte can leave exactly these bytes.
    procedure HtmlLong(): Text
    begin
        exit(HtmlHead() + PadStr('', 60, 'y'));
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

    // Opens the file for writing and writes T from its first byte: the rest of the file stays.
    procedure OverwriteStart(Name: Text; T: Text)
    var
        F: File;
        OutS: OutStream;
    begin
        F.WriteMode(true);
        F.Open(Name, TextEncoding::UTF8);
        F.CreateOutStream(OutS);
        OutS.WriteText(T);
        F.Close();
    end;

    // Opens the file for writing and closes it without a write.
    procedure OpenWriteClose(Name: Text)
    var
        F: File;
    begin
        F.WriteMode(true);
        F.Open(Name);
        F.Close();
    end;

    procedure FirstByte(Name: Text) B: Byte
    var
        F: File;
        InS: InStream;
    begin
        F.Open(Name);
        F.CreateInStream(InS);
        InS.Read(B);
        F.Close();
    end;

    procedure Rendered(): Text
    var
        Buffer: Record "AR1 Buffer";
        OutS: OutStream;
        InS: InStream;
        Html: Text;
    begin
        EnsureRow();
        Buffer.Content.CreateOutStream(OutS, TextEncoding::UTF8);
        Report.SaveAs(Report::"AR1 Word", '', ReportFormat::Html, OutS);
        Buffer.Content.CreateInStream(InS, TextEncoding::UTF8);
        InS.Read(Html);
        exit(Html);
    end;

    procedure SaveHtml(Name: Text)
    var
        F: File;
        OutS: OutStream;
    begin
        EnsureRow();
        F.Create(Name);
        F.CreateOutStream(OutS);
        Report.SaveAs(Report::"AR1 Word", '', ReportFormat::Html, OutS);
        F.Close();
    end;

    procedure SavePdf(Name: Text)
    var
        F: File;
        OutS: OutStream;
    begin
        EnsureRow();
        F.Create(Name);
        F.CreateOutStream(OutS);
        Report.SaveAs(Report::"AR1 Word", '', ReportFormat::Pdf, OutS);
        F.Close();
    end;

    // The call Email Message Impl. makes in ReplaceRgbaColorsWithRgb.
    procedure Replaced(Body: Text): Text
    var
        Rx: DotNet AR1Regex;
    begin
        exit(Rx.Replace(Body, 'rgba\((\d{1,3}),\s*(\d{1,3}),\s*(\d{1,3}),\s*1(\.0{0,2})?\)', 'rgb($1, $2, $3)'));
    end;

    local procedure EnsureRow()
    var
        R: Record "AR1 Row";
    begin
        if R.IsEmpty() then begin
            R.No := 1;
            R.Insert();
        end;
    end;
}

dotnet
{
    assembly("netstandard")
    {
        type("System.Text.RegularExpressions.Regex"; AR1Regex) { }
    }
}
