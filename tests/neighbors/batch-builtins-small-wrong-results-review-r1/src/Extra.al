// The shapes review round 1 named that no corpus PR 2770 cell covers: reads of a saved PDF, InStream.Length and a saved
// report's stream after Media.ImportStream (the CopyStream cells are those of corpus PR 2648, RPTStreamLengthWrites.al). All five expectations here passed on a BC 28.5 container
// (standalone app; observe result standalone-saved-report-import-probe-742f79dc840f.json).
table 59975 "LT R1 Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(4; Doc; Media) { }
        field(5; Data; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 59975 "LT R1 Import Uses"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Saved(var Holder: Codeunit "Temp Blob"; var InS: InStream)
    var
        OutS: OutStream;
    begin
        Holder.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT AM Word Rpt", '', ReportFormat::Pdf, OutS);
        Holder.CreateInStream(InS, TextEncoding::Windows);
    end;

    local procedure Import(var InS: InStream)
    var
        Row: Record "LT R1 Row" temporary;
    begin
        Row.Id := 1;
        Row.Insert();
        Row.Doc.ImportStream(InS, '');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('result', Actual);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;

    [Test]
    procedure Length_AfterImport()
    var
        Holder: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
    begin
        Holder.CreateOutStream(OutS);
        OutS.WriteText('abcdefghij');
        Holder.CreateInStream(InS);
        Import(InS);
        Check(Format(InS.Length()), '10');
    end;

    [Test]
    procedure SavedPdf_ReadText4_AfterImport()
    var
        Holder: Codeunit "Temp Blob";
        InS: InStream;
        T: Text;
    begin
        Saved(Holder, InS);
        Import(InS);
        InS.ReadText(T, 4);
        Check(T, '%PDF');
    end;

    [Test]
    procedure SavedReport_ImportStream_ThenCopyStream()
    var
        Holder: Codeunit "Temp Blob";
        Copy: Record "LT R1 Row" temporary;
        InS: InStream;
        CopyOut: OutStream;
        Copied: Boolean;
        Again: Record "LT R1 Row" temporary;
        AgainOut: OutStream;
    begin
        Saved(Holder, InS);
        Import(InS);
        Copy.Data.CreateOutStream(CopyOut);
        Copied := CopyStream(CopyOut, InS);
        Again.Data.CreateOutStream(AgainOut);
        CopyStream(AgainOut, InS);
        Check(StrSubstNo('%1,%2,%3', Copied, Copy.Data.HasValue(), Again.Data.HasValue()), 'Yes,Yes,No');
    end;

    [Test]
    procedure SavedReport_ImportStream_Twice()
    var
        Holder: Codeunit "Temp Blob";
        Row: Record "LT R1 Row" temporary;
        InS: InStream;
    begin
        Saved(Holder, InS);
        Row.Id := 1;
        Row.Insert();
        Row.Doc.ImportStream(InS, '');
        Row.Doc.ImportStream(InS, '');
        Check(Format(Row.Doc.HasValue()), 'Yes');
    end;

    [Test]
    procedure SavedPdf_ReadByte_AfterImport()
    var
        Holder: Codeunit "Temp Blob";
        InS: InStream;
        B: Byte;
        N: Integer;
    begin
        Saved(Holder, InS);
        Import(InS);
        N := InS.Read(B);
        Check(StrSubstNo('%1,%2,%3', N, InS.Position(), InS.EOS()), '1,2,No');
    end;
}
