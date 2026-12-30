table 52010 "RPT Breaks Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; ParentId; Integer) { }
        field(3; Payload; Text[100]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

report 52014 "RPT Breaks Pdf"
{
    DefaultLayout = Word;
    WordLayout = './src/NeutralWord.docx';

    dataset
    {
        dataitem(Header; "RPT Breaks Row")
        {
            DataItemTableView = sorting(Id);
            column(PayloadText; PayloadText) { }

            trigger OnAfterGetRecord()
            var
                CrLf: Text[2];
                LineNo: Integer;
            begin
                case Payload of
                    'plain':
                        PayloadText := 'Red Blue';
                    'paired', 'stacked', 'many':
                        begin
                            CrLf[1] := 13;
                            CrLf[2] := 10;
                            PayloadText := 'Red' + CrLf + 'Blue';
                            if Payload = 'stacked' then
                                PayloadText += CrLf + 'Green';
                            if Payload = 'many' then begin
                                PayloadText := PadStr('Red', 1024, 'x');
                                for LineNo := 1 to 10 do
                                    PayloadText += CrLf + Format(LineNo);
                            end;
                        end;
                    else
                        Error('The caller did not select the intended row.');
                end;
            end;
        }
    }

    trigger OnPostReport()
    begin
        if PayloadText = '' then
            Error('The selected report row was not read.');
    end;

    var
        PayloadText: Text;
}

// local object: a second Word layout binds the computed column instead of leaving it unused.
report 69896 "RPT Breaks Bound Pdf"
{
    DefaultLayout = Word;
    WordLayout = './src/RptBreaksBound.docx';

    dataset
    {
        dataitem(Row; "RPT Breaks Row")
        {
            DataItemTableView = sorting(Id);
            column(RowTxt; RowTxt) { }

            trigger OnAfterGetRecord()
            var
                CrLf: Text[2];
                LineNo: Integer;
            begin
                case Payload of
                    'plain':
                        RowTxt := 'Red Blue';
                    'paired', 'stacked', 'many':
                        begin
                            CrLf[1] := 13;
                            CrLf[2] := 10;
                            RowTxt := 'Red' + CrLf + 'Blue';
                            if Payload = 'stacked' then
                                RowTxt += CrLf + 'Green';
                            if Payload = 'many' then begin
                                RowTxt := PadStr('Red', 1024, 'x');
                                for LineNo := 1 to 10 do
                                    RowTxt += CrLf + Format(LineNo);
                            end;
                        end;
                    else
                        Error('The caller did not select the intended row.');
                end;
            end;
        }
    }

    trigger OnPostReport()
    begin
        if RowTxt = '' then
            Error('The selected report row was not read.');
    end;

    var
        RowTxt: Text;
}

codeunit 52013 "RPT Breaks Link Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed(Id: Integer; ParentId: Integer; Payload: Text[100])
    var
        Row: Record "RPT Breaks Row";
    begin
        Row.Id := Id;
        Row.ParentId := ParentId;
        Row.Payload := Payload;
        Row.Insert();
    end;
    local procedure Initialize()
    var
        Row: Record "RPT Breaks Row";
    begin
        Row.DeleteAll();
    end;

    [Test]
    procedure SavePdf_RecordRef_ComputedTextWithoutLineBreak()
    begin
        Initialize();
        AssertPdfForSelectedRow('plain');
    end;

    [Test]
    procedure SavePdf_RecordRef_ComputedTextWithCrLf()
    begin
        Initialize();
        AssertPdfForSelectedRow('paired');
    end;

    [Test]
    procedure SavePdf_RecordRef_ComputedTextWithRepeatedCrLf()
    begin
        Initialize();
        AssertPdfForSelectedRow('stacked');
    end;

    [Test]
    procedure SavePdf_RecordRef_CrLfManyPairs()
    // CLAIM: Ten CRLF pairs after a long first line produce a PDF.
    begin
        Initialize();
        AssertPdfForSelectedRow('many');
    end;

    [Test]
    procedure SavePdf_RecordRef_CrLfBoundColumn()
    // CLAIM: A Word layout bound to the computed multiline column produces a PDF.
    var
        Row: Record "RPT Breaks Row";
        TempBlob: Codeunit "Temp Blob";
        Source: RecordRef;
        Output: OutStream;
    begin
        Initialize();
        Seed(1, 0, 'paired');
        Seed(2, 0, 'unselected');
        Row.SetRange(Id, 1);
        Source.GetTable(Row);
        TempBlob.CreateOutStream(Output);
        if not Report.SaveAs(Report::"RPT Breaks Bound Pdf", '', ReportFormat::Pdf, Output, Source) then
            Error('Saving with the bound layout returned false.');
        Source.Close();
        CheckPdf(TempBlob);
    end;

    [Test]
    procedure SavePdf_RecordRef_CrLfStatement()
    // CLAIM: A statement call produces a PDF.
    var
        Row: Record "RPT Breaks Row";
        TempBlob: Codeunit "Temp Blob";
        Source: RecordRef;
        Output: OutStream;
    begin
        Initialize();
        Seed(1, 0, 'paired');
        Seed(2, 0, 'unselected');
        Row.SetRange(Id, 1);
        Source.GetTable(Row);
        TempBlob.CreateOutStream(Output);
        Report.SaveAs(Report::"RPT Breaks Pdf", '', ReportFormat::Pdf, Output, Source);
        Source.Close();
        CheckPdf(TempBlob);
    end;

    [Test]
    procedure SavePdf_RecordRef_CrLfTryUsed()
    // CLAIM: A checked TryFunction call succeeds and produces a PDF.
    var
        Row: Record "RPT Breaks Row";
        TempBlob: Codeunit "Temp Blob";
        Source: RecordRef;
        Output: OutStream;
    begin
        Initialize();
        Seed(1, 0, 'paired');
        Seed(2, 0, 'unselected');
        Row.SetRange(Id, 1);
        Source.GetTable(Row);
        TempBlob.CreateOutStream(Output);
        if not TrySavePdf(Output, Source) then
            Error('The PDF save failed: %1', GetLastErrorText());
        Source.Close();
        CheckPdf(TempBlob);
    end;

    [Test]
    procedure SavePdf_RecordRef_CrLfTryUnused()
    // CLAIM: A TryFunction called as a statement produces a PDF.
    var
        Row: Record "RPT Breaks Row";
        TempBlob: Codeunit "Temp Blob";
        Source: RecordRef;
        Output: OutStream;
    begin
        Initialize();
        Seed(1, 0, 'paired');
        Seed(2, 0, 'unselected');
        Row.SetRange(Id, 1);
        Source.GetTable(Row);
        TempBlob.CreateOutStream(Output);
        TrySavePdf(Output, Source);
        Source.Close();
        CheckPdf(TempBlob);
    end;

    [TryFunction]
    local procedure TrySavePdf(var Output: OutStream; var Source: RecordRef)
    begin
        if not Report.SaveAs(Report::"RPT Breaks Pdf", '', ReportFormat::Pdf, Output, Source) then
            Error('SaveAs returned false.');
    end;

    local procedure CheckPdf(var TempBlob: Codeunit "Temp Blob")
    var
        Input: InStream;
        Signature: Text[5];
    begin
        TempBlob.CreateInStream(Input, TextEncoding::Windows);
        Input.ReadText(Signature, 5);
        if Signature <> '%PDF-' then
            Error('Expected a PDF stream.');
    end;

    local procedure AssertPdfForSelectedRow(PayloadMode: Text[100])
    var
        Row: Record "RPT Breaks Row";
        TempBlob: Codeunit "Temp Blob";
        Source: RecordRef;
        Output: OutStream;
        Input: InStream;
        Signature: Text[5];
    begin
        Seed(1, 0, PayloadMode);
        Seed(2, 0, 'unselected');
        Row.SetRange(Id, 1);
        Source.GetTable(Row);
        TempBlob.CreateOutStream(Output);
        if not Report.SaveAs(Report::"RPT Breaks Pdf", '', ReportFormat::Pdf, Output, Source) then
            Error('Saving the selected row to PDF returned false.');
        Source.Close();
        TempBlob.CreateInStream(Input, TextEncoding::Windows);
        Input.ReadText(Signature, 5);
        if Signature <> '%PDF-' then
            Error('The selected row did not produce a PDF stream.');
    end;
}
