codeunit 77206 "NB SL Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Served_Pdf()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Served_Word()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Word, Row);
        Row.Data.CreateInStream(InS);
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Served_Html()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Html, Row);
        Row.Data.CreateInStream(InS);
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Served_Excel()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
    begin
        Save(Report::"NB SL Excel", ReportFormat::Excel, Row);
        Row.Data.CreateInStream(InS);
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Served_ZeroOnTheLeft()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Check('Yes|No', Format(0 < InS.Length()) + '|' + Format(0 = InS.Length()));
    end;

    [Test]
    procedure Served_HeldInABigInteger()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        N: BigInteger;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        N := InS.Length();
        Check('Yes|Yes', Format(N > 0) + '|' + Format(N <> 0));
    end;

    [Test]
    procedure Served_DatabaseRecord()
    var
        Row: Record "NB SL Row";
        InS: InStream;
    begin
        Row.Id := 1;
        Out(Row);
        Row.Insert();
        Commit();
        Clear(Row);
        Row.Get(1);
        Row.CalcFields(Data);
        Row.Data.CreateInStream(InS);
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Served_TempBlob()
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
    begin
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB SL Word", '', ReportFormat::Pdf, OutS);
        TempBlob.CreateInStream(InS);
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Served_AfterReadText()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        Head: Text;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS, TextEncoding::Windows);
        InS.ReadText(Head, 5);
        Check('%PDF-|No|Yes|Yes', Head + '|' + Signs(InS));
    end;

    [Test]
    procedure Served_HandedOn()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        Receiver: Codeunit "NB SL Receiver";
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Check('No|Yes|No|Yes', Receiver.ByValue(InS) + '|' + Receiver.ByVar(InS));
    end;

    [Test]
    procedure Served_LengthThenMediaImportStream()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        Target: Record "NB SL Row";
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        if InS.Length() = 0 then
            Error('empty');
        Target.Id := 2;
        Target.Insert();
        Target.Doc.ImportStream(InS, '');
        Target.Modify();
        Check('Yes', Format(Target.Doc.HasValue()));
    end;

    [Test]
    procedure Served_StreamOnACopy()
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
        Check('No|Yes|Yes|No|Yes|Yes', Signs(Copied) + '|' + Signs(InS));
    end;

    [Test]
    procedure Served_WrittenOver()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        OutS: OutStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateOutStream(OutS);
        OutS.WriteText('SIG');
        Row.Data.CreateInStream(InS);
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Served_StreamMadeBeforeTheSave()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        OutS: OutStream;
    begin
        Seed();
        Row.Data.CreateInStream(InS);
        Row.Data.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB SL Word", '', ReportFormat::Pdf, OutS);
        Check('No|Yes|Yes', Signs(InS));
    end;

    [Test]
    procedure Served_CopyOfAFileStream()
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
