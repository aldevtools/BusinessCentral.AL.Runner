codeunit 98701 "PATN Tests"
{
    Subtype = Test;

    var
        Blob: Codeunit "Temp Blob";
        State: Codeunit "PATN State";

    local procedure Save(ReportId: Integer; Scenario: Text)
    var
        OutStr: OutStream;
    begin
        State.Set(Scenario);
        Blob.CreateOutStream(OutStr);
        Report.SaveAs(ReportId, '', ReportFormat::Pdf, OutStr);
    end;

    local procedure Read(var InStr: InStream) Result: Text
    var
        Pdf: Codeunit "PDF Document";
        Name: Text;
    begin
        foreach Name in Pdf.GetAttachmentNames(InStr) do
            Result += '[' + Name + ']';
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure RefusedSecondSave_ListsTheEarlierFile()
    var
        InStr: InStream;
    begin
        Clear(Blob);
        Save(Report::"PATN Report", 'ONE');
        asserterror Save(Report::"PATN Report", 'PRIMOTHER');
        Blob.CreateInStream(InStr);
        Expect('[factur-x.xml]', Read(InStr));
    end;

    [Test]
    procedure AnswerUsed_AttachmentObject_Saves()
    var
        OutStr: OutStream;
    begin
        Clear(Blob);
        State.Set('PRIMOTHER');
        Blob.CreateOutStream(OutStr);
        if not Report.SaveAs(Report::"PATN Report", '', ReportFormat::Pdf, OutStr) then
            Error('answer false: %1', GetLastErrorText());
    end;

    [Test]
    procedure PayloadWithUnmeasuredVersion_ReadIsRefused()
    var
        InStr: InStream;
    begin
        Clear(Blob);
        Save(Report::"PATN Report", 'UNMEASURED');
        Blob.CreateInStream(InStr);
        Read(InStr);
    end;

    [Test]
    procedure RawBytes_ReadTextIsRefused()
    var
        InStr: InStream;
        Line: Text;
    begin
        Clear(Blob);
        Save(Report::"PATN Report", 'ONE');
        Blob.CreateInStream(InStr);
        InStr.ReadText(Line);
    end;

    [Test]
    procedure OneFile_EosAfterClassRead()
    var
        InStr: InStream;
    begin
        Clear(Blob);
        Save(Report::"PATN Report", 'ONE');
        Blob.CreateInStream(InStr);
        Expect('[factur-x.xml]', Read(InStr));
        Error('eos %1', InStr.EOS());
    end;

    [Test]
    procedure NewStreamAfterClassRead_EosAnswers()
    var
        InStr: InStream;
        Again: InStream;
    begin
        Clear(Blob);
        Save(Report::"PATN Report", 'ONE');
        Blob.CreateInStream(InStr);
        Read(InStr);
        Blob.CreateInStream(Again);
        Expect('No', Format(Again.EOS()));
    end;

    [Test]
    procedure EmptyList_ReadByClass()
    var
        InStr: InStream;
    begin
        Clear(Blob);
        Save(Report::"PATN Report", '');
        Blob.CreateInStream(InStr);
        Expect('', Read(InStr));
    end;

    [Test]
    procedure EmptyList_PositionAfterClassRead()
    var
        InStr: InStream;
    begin
        Clear(Blob);
        Save(Report::"PATN Report", '');
        Blob.CreateInStream(InStr);
        Read(InStr);
        Error('position %1', InStr.Position);
    end;

    [Test]
    procedure EmptyList_CopyStreamAfterClassRead()
    var
        Copy: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Clear(Blob);
        Save(Report::"PATN Report", '');
        Blob.CreateInStream(InStr);
        Read(InStr);
        Copy.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Error('copied %1', Copy.Length());
    end;

    [Test]
    procedure EmptyList_ImportStreamAfterClassRead()
    var
        Picture: Record "PATN Picture";
        InStr: InStream;
    begin
        Clear(Blob);
        Save(Report::"PATN Report", '');
        Blob.CreateInStream(InStr);
        Read(InStr);
        Picture.Files.ImportStream(InStr, 'f');
    end;

    [Test]
    procedure EmptyList_EosAfterClassRead()
    var
        InStr: InStream;
    begin
        Clear(Blob);
        Save(Report::"PATN Report", '');
        Blob.CreateInStream(InStr);
        Read(InStr);
        Error('eos %1', InStr.EOS());
    end;

    [Test]
    procedure EmptyList_PositionSetAfterClassRead()
    var
        InStr: InStream;
    begin
        Clear(Blob);
        Save(Report::"PATN Report", '');
        Blob.CreateInStream(InStr);
        Read(InStr);
        InStr.Position := 1;
        Expect('1', Format(InStr.Position));
    end;

    [Test]
    procedure NoTrigger_PositionAfterClassRead()
    var
        InStr: InStream;
    begin
        Clear(Blob);
        Save(Report::"PATN No Trigger", '');
        Blob.CreateInStream(InStr);
        Read(InStr);
        Error('position %1', InStr.Position);
    end;

    // Import replaces the Blob's content, so only the mark on the stream is left to refuse the position.
    [Test]
    procedure BlobImported_PositionAfterClassRead()
    var
        Picture: Record "PATN Picture";
        InStr: InStream;
        OutStr: OutStream;
        TextFile: File;
    begin
        TextFile.Create('C:\patn.txt');
        TextFile.CreateOutStream(OutStr);
        OutStr.WriteText('other content');
        TextFile.Close();
        Clear(OutStr);
        State.Set('');
        Picture.Data.CreateOutStream(OutStr);
        Report.SaveAs(Report::"PATN Report", '', ReportFormat::Pdf, OutStr);
        Picture.Data.CreateInStream(InStr);
        Read(InStr);
        Picture.Data.Import('C:\patn.txt');
        Error('position %1', InStr.Position);
    end;

    local procedure OuterListsItsOwnFile(Scenario: Text)
    var
        InStr: InStream;
    begin
        Clear(Blob);
        Save(Report::"PATN Outer", Scenario);
        Blob.CreateInStream(InStr);
        Expect('[a.xml]', Read(InStr));
    end;

    [Test]
    procedure InnerRunAttaches_OuterListsItsOwnFile()
    begin
        OuterListsItsOwnFile('ONE');
    end;

    [Test]
    procedure InnerRunUnmeasuredPayload_OuterListsItsOwnFile()
    begin
        OuterListsItsOwnFile('UNMEASURED');
    end;

    [Test]
    procedure InnerRunRefusedPayload_OuterListsItsOwnFile()
    begin
        OuterListsItsOwnFile('PRIMOTHER');
    end;

    [Test]
    procedure InnerRunAttaches_OuterWithoutTrigger_ReadAsBefore()
    var
        InStr: InStream;
    begin
        Clear(Blob);
        Save(Report::"PATN Outer No Trigger", 'ONE');
        Blob.CreateInStream(InStr);
        Read(InStr);
    end;

    [Test]
    procedure InnerRunExtensionAttaches_RefusedAsBefore()
    begin
        Clear(Blob);
        Save(Report::"PATN Outer Of Extension", '');
    end;
}
