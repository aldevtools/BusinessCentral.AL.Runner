// A copy from a drained stream. Its own codeunit: no refused test runs before, so the outcome carries no such flag.
codeunit 77208 "NB SL Drained Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Main_CopyAfterMediaImportStream()
    var
        Row: Record "NB SL Row" temporary;
        Target: Record "NB SL Row" temporary;
        Second: Record "NB SL Row" temporary;
        InS: InStream;
        OutS: OutStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Target.Doc.ImportStream(InS, '');
        Second.Other.CreateOutStream(OutS);
        CopyStream(OutS, InS);
        Check('No|Yes', Format(Second.Other.HasValue()) + '|' + Format(Second.Other.Length > 0));
    end;

    [Test]
    procedure Other_SecondCopy()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        Second: Record "NB SL Row" temporary;
        Copied: InStream;
        OutS: OutStream;
        OutT: OutStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Row.Other.CreateOutStream(OutS);
        CopyStream(OutS, InS);
        Second.Other.CreateOutStream(OutT);
        CopyStream(OutT, InS);
        Second.Other.CreateInStream(Copied);
        Check('Yes|No|No', Signs(Copied));
    end;

    [Test]
    procedure Main_SecondCopy_BlobLength()
    var
        Row: Record "NB SL Row" temporary;
        InS: InStream;
        Second: Record "NB SL Row" temporary;
        OutS: OutStream;
        OutT: OutStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Row.Other.CreateOutStream(OutS);
        CopyStream(OutS, InS);
        Second.Other.CreateOutStream(OutT);
        CopyStream(OutT, InS);
        Check('No|No', Format(Second.Other.Length() > 0) + '|' + Format(Second.Other.HasValue()));
    end;

    [Test]
    procedure Other_DrainedCopyInAFile()
    var
        Row: Record "NB SL Row" temporary;
        F: File;
        InS: InStream;
        Copied: InStream;
        OutS: OutStream;
        OutF: OutStream;
    begin
        Save(Report::"NB SL Word", ReportFormat::Pdf, Row);
        Row.Data.CreateInStream(InS);
        Row.Other.CreateOutStream(OutS);
        CopyStream(OutS, InS);
        F.Create('nb-sl-drained.bin');
        F.CreateOutStream(OutF);
        CopyStream(OutF, InS);
        F.Close();
        F.Open('nb-sl-drained.bin');
        F.CreateInStream(Copied);
        Check('Yes|No|No', Signs(Copied));
    end;

    [Test]
    procedure Other_CopyOfAnUnloadedBlob()
    var
        Row: Record "NB SL Row";
        Target: Record "NB SL Row" temporary;
        InS: InStream;
        Copied: InStream;
        OutS: OutStream;
    begin
        Row.Id := 4;
        Out(Row);
        Row.Insert();
        Commit();
        Clear(Row);
        Row.Get(4);
        Row.Data.CreateInStream(InS);
        Target.Other.CreateOutStream(OutS);
        CopyStream(OutS, InS);
        Target.Other.CreateInStream(Copied);
        Check('No|No|Yes|No|No', Format(Target.Other.Length() > 0) + '|' + Format(Target.Other.HasValue()) + '|' + Signs(Copied));
    end;

    [Test]
    procedure Other_CopyOfAClearedTempBlobThroughAFile()
    var
        TempBlob: Codeunit "Temp Blob";
        Target: Record "NB SL Row" temporary;
        F: File;
        OutS: OutStream;
        OutF: OutStream;
        InS: InStream;
        FromFile: InStream;
        Copied: InStream;
    begin
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB SL Word", '', ReportFormat::Pdf, OutS);
        TempBlob.CreateInStream(InS);
        Clear(TempBlob);
        F.Create('nb-sl-cleared.bin');
        F.CreateOutStream(OutF);
        CopyStream(OutF, InS);
        F.Close();
        F.Open('nb-sl-cleared.bin');
        F.CreateInStream(FromFile);
        Target.Other.CreateOutStream(OutS);
        CopyStream(OutS, FromFile);
        Target.Other.CreateInStream(Copied);
        Check('Yes|No|No', Signs(Copied));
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
