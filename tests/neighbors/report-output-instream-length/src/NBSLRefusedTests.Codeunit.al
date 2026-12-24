codeunit 77205 "NB SL Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_Format()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Check('x', Format(InS.Length()));
    end;

    [Test]
    procedure Refused_OverAThousand()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Check('x', Format(InS.Length() > 1000));
    end;

    [Test]
    procedure Refused_AgainstOne()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Check('x', Format(InS.Length() > 1));
    end;

    [Test]
    procedure Refused_EqualsBlobLength()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Check('x', Format(InS.Length() = Row.Data.Length()));
    end;

    [Test]
    procedure Refused_Arithmetic()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Check('x', Format(InS.Length() + 1 > 0));
    end;

    [Test]
    procedure Refused_StrSubstNoCompared()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Check('x', Format(StrSubstNo('%1', InS.Length()) = ''));
    end;

    [Test]
    procedure Refused_ReadAfterTheLength()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        Head: Text;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        if InS.Length() > 0 then
            InS.ReadText(Head);
        Check('x', Head);
    end;

    [Test]
    procedure Refused_FileStream()
    var
        F: File;
        InS: InStream;
    begin
        Seed();
        Report.SaveAsPdf(Report::"NB SL Word", 'nb-sl.pdf');
        F.Open('nb-sl.pdf');
        F.CreateInStream(InS);
        Check('x', Signs(InS));
    end;

    // No session of this run wrote the file (flags.txt).
    [Test]
    procedure Refused_CopyOfAnEarlierSessionsFile()
    var
        Row: Record "NB SL Row" temporary;
        F: File;
        FromFile: InStream;
        InS: InStream;
        OutS: OutStream;
    begin
        F.Open('nb-sl-earlier.html');
        F.CreateInStream(FromFile);
        Row.Data.CreateOutStream(OutS);
        CopyStream(OutS, FromFile);
        Row.Data.CreateInStream(InS);
        Check('x', Signs(InS));
    end;

    [Test]
    procedure Refused_StreamOnACopy()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        Copied: InStream;
        OutS: OutStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Row.Other.CreateOutStream(OutS);
        CopyStream(OutS, InS);
        Row.Other.CreateInStream(Copied);
        Check('x', Signs(Copied));
    end;

    [Test]
    procedure Refused_CopyOfAFileStream()
    var
        Row: Record "NB SL Row" temporary;
        F: File;
        FromFile: InStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Seed();
        Report.SaveAsPdf(Report::"NB SL Word", 'nb-sl-copy.pdf');
        F.Open('nb-sl-copy.pdf');
        F.CreateInStream(FromFile);
        Row.Data.CreateOutStream(OutS);
        CopyStream(OutS, FromFile);
        Row.Data.CreateInStream(InS);
        Check('x', Signs(InS));
    end;

    [Test]
    procedure Refused_CopyOfAReplacedStream()
    var
        Row: Record "NB SL Row" temporary;
        Blank: Record "NB SL Row" temporary;
        InS: InStream;
        Copied: InStream;
        OutS: OutStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Row.Data := Blank.Data;
        Row.Other.CreateOutStream(OutS);
        CopyStream(OutS, InS);
        Row.Other.CreateInStream(Copied);
        Check('x', Signs(Copied));
    end;

    [Test]
    procedure Refused_StreamMadeBeforeTheSave()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        OutS: OutStream;
    begin
        Seed();
        Row.Data.CreateInStream(InS);
        Row.Data.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB SL Word", '', ReportFormat::Pdf, OutS);
        Check('x', Signs(InS));
    end;

    // Corpus PR 2077, InStreamBeforeBlobWrite.al:812: BC reads nothing through this reader.
    [Test]
    procedure Refused_ReaderBeforeTheSaveAfterCalcFields()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        OutS: OutStream;
    begin
        Seed();
        Row.Data.CreateOutStream(OutS);
        Row.CalcFields(Data);
        Row.Data.CreateInStream(InS);
        Report.SaveAs(Report::"NB SL Word", '', ReportFormat::Pdf, OutS);
        Check('x', Signs(InS));
    end;

    [Test]
    procedure Refused_WrittenTemporary_NewOutStream()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        OutS: OutStream;
        Later: OutStream;
    begin
        Seed();
        Row.Data.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB SL Word", '', ReportFormat::Pdf, OutS);
        Row.Data.CreateInStream(InS);
        Row.Data.CreateOutStream(Later);
        Later.WriteText('SIG');
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Refused_WrittenTemporary_SavesOutStream()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        OutS: OutStream;
    begin
        Seed();
        Row.Data.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB SL Word", '', ReportFormat::Pdf, OutS);
        Row.Data.CreateInStream(InS);
        OutS.WriteText('SIG');
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Refused_WrittenStored_NewOutStream()
    var
        Row: Record "NB SL Row";
        InS: InStream;
        OutS: OutStream;
        Later: OutStream;
    begin
        Seed();
        Row.Data.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB SL Word", '', ReportFormat::Pdf, OutS);
        Row.Data.CreateInStream(InS);
        Row.Data.CreateOutStream(Later);
        Later.WriteText('SIG');
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Refused_WrittenStored_SavesOutStream()
    var
        Row: Record "NB SL Row";
        InS: InStream;
        OutS: OutStream;
    begin
        Seed();
        Row.Data.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB SL Word", '', ReportFormat::Pdf, OutS);
        Row.Data.CreateInStream(InS);
        OutS.WriteText('SIG');
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Refused_WrittenTempBlob_NewOutStream()
    var
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
        Later: OutStream;
    begin
        Seed();
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB SL Word", '', ReportFormat::Pdf, OutS);
        TempBlob.CreateInStream(InS);
        TempBlob.CreateOutStream(Later);
        Later.WriteText('SIG');
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Refused_WrittenTempBlob_SavesOutStream()
    var
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
    begin
        Seed();
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB SL Word", '', ReportFormat::Pdf, OutS);
        TempBlob.CreateInStream(InS);
        OutS.WriteText('SIG');
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Refused_ExportStreamIntoTheSavedBlob()
    var
        Row: Record "NB SL Row" temporary;
        Target: Record "NB SL Row" temporary;
        InS: InStream;
        OutS: OutStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Target.Doc.ImportStream(InS, '');
        Row.Data.CreateOutStream(OutS);
        Target.Doc.ExportStream(OutS);
        Row.Data.CreateInStream(InS);
        Check('No|Yes|Yes', Signs(InS));
    end;

    local procedure Seed()
    var
        Row: Record "NB SL Row";
    begin
        if not Row.Get(100) then begin
            Row.Id := 100;
            Row.Insert();
        end;
    end;

    local procedure Out(var Row: Record "NB SL Row")
    var
        OutS: OutStream;
    begin
        Seed();
        Row.Data.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB SL Word", '', ReportFormat::Pdf, OutS);
    end;

    local procedure Save(ReportId: Integer; Fmt: ReportFormat; var Row: Record "NB SL Row" temporary)
    var
        OutS: OutStream;
    begin
        Seed();
        Row.Data.CreateOutStream(OutS);
        Report.SaveAs(ReportId, '', Fmt, OutS);
    end;

    local procedure StreamOfALocalTempBlob(var InS: InStream)
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Seed();
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB SL Word", '', ReportFormat::Pdf, OutS);
        TempBlob.CreateInStream(InS);
    end;

    local procedure Signs(var InS: InStream): Text
    begin
        exit(Format(InS.Length() = 0) + '|' + Format(InS.Length() > 0) + '|' + Format(InS.Length() <> 0));
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;
}
