table 69660 "RNR Pdf Text Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Mode; Text[30]) { }
        field(3; StoredText; Text[100]) { }
        field(4; "Report Blob"; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

report 69661 "RNR Pdf Text Report"
{
    DefaultLayout = Word;
    WordLayout = './src/NeutralWord.docx';

    dataset
    {
        dataitem(Row; "RNR Pdf Text Row")
        {
            DataItemTableView = sorting(Id);
            column(ComputedText; ComputedText) { }
            column(StoredText; StoredText) { }

            trigger OnAfterGetRecord()
            var
                Cr: Char;
                Lf: Char;
                CrLf: Text[2];
            begin
                Cr := 13;
                Lf := 10;
                CrLf[1] := Cr;
                CrLf[2] := Lf;
                case Mode of
                    'plain':
                        ComputedText := 'Red Blue';
                    'pair':
                        ComputedText := 'Red' + CrLf + 'Blue';
                    'two pairs':
                        ComputedText := 'Red' + CrLf + 'Blue' + CrLf + 'Green';
                    'bare CR':
                        ComputedText := 'Red' + Format(Cr) + 'Blue';
                    'bare LF':
                        ComputedText := 'Red' + Format(Lf) + 'Blue';
                    'trailing pair':
                        ComputedText := 'Red' + CrLf;
                    else
                        Error('Unexpected report row.');
                end;
            end;
        }
    }

    var
        ComputedText: Text;
}

codeunit 69662 "RNR Pdf Text Fixture"
{
    procedure WithRecordRef(Mode: Text[30])
    var
        Source: RecordRef;
        Buffer: Record "RNR Pdf Text Row" temporary;
        Output: OutStream;
    begin
        PrepareSource(Mode, '', Source);
        Buffer."Report Blob".CreateOutStream(Output);
        if not Report.SaveAs(Report::"RNR Pdf Text Report", '', ReportFormat::Pdf, Output, Source) then
            Error('The PDF save returned false.');
        Source.Close();
        AssertPdf(Buffer);
    end;

    procedure WithStoredCrLf()
    var
        CrLf: Text[2];
        Source: RecordRef;
        Buffer: Record "RNR Pdf Text Row" temporary;
        Output: OutStream;
    begin
        CrLf[1] := 13;
        CrLf[2] := 10;
        PrepareSource('plain', 'Red' + CrLf + 'Blue', Source);
        Buffer."Report Blob".CreateOutStream(Output);
        if not Report.SaveAs(Report::"RNR Pdf Text Report", '', ReportFormat::Pdf, Output, Source) then
            Error('The PDF save returned false.');
        Source.Close();
        AssertPdf(Buffer);
    end;

    procedure WithoutRecordRef()
    var
        Source: RecordRef;
        Buffer: Record "RNR Pdf Text Row" temporary;
        Output: OutStream;
    begin
        PrepareSource('pair', '', Source);
        Source.Close();
        Buffer."Report Blob".CreateOutStream(Output);
        if not Report.SaveAs(Report::"RNR Pdf Text Report", '', ReportFormat::Pdf, Output) then
            Error('The PDF save returned false.');
        AssertPdf(Buffer);
    end;

    procedure AsXml()
    var
        Source: RecordRef;
        Buffer: Record "RNR Pdf Text Row" temporary;
        Output: OutStream;
    begin
        PrepareSource('pair', '', Source);
        Buffer."Report Blob".CreateOutStream(Output);
        if not Report.SaveAs(Report::"RNR Pdf Text Report", '', ReportFormat::Xml, Output, Source) then
            Error('The XML save returned false.');
        Source.Close();
        if not Buffer."Report Blob".HasValue() then
            Error('The XML stream was empty.');
    end;

    local procedure PrepareSource(Mode: Text[30]; Stored: Text[100]; var Source: RecordRef)
    var
        Row: Record "RNR Pdf Text Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Mode := Mode;
        Row.StoredText := Stored;
        Row.Insert();
        Row.SetRange(Id, 1);
        Source.GetTable(Row);
    end;

    local procedure AssertPdf(var Buffer: Record "RNR Pdf Text Row" temporary)
    var
        Input: InStream;
        Signature: Text[5];
    begin
        Buffer."Report Blob".CreateInStream(Input, TextEncoding::Windows);
        Input.ReadText(Signature, 5);
        if Signature <> '%PDF-' then
            Error('The stream did not contain a PDF signature.');
    end;
}
