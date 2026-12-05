// Neighbors of CopyStream from an InStream into an OutStream of the same Blob (corpus PR 1848,
// ImageHandlerScale.al:555: Image Handler Management.ScaleDownFromBlob within its limits copies the blob onto itself and
// the blob then holds its bytes twice). The measured test passes on 12 bytes; each neighbor reports the length it sees as its
// error text.
codeunit 72991 "NB10021 Self Copy"
{
    Subtype = Test;

    local procedure Fill(var TempBlob: Codeunit "Temp Blob"; Content: Text)
    var
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        OutStr.WriteText(Content);
    end;

    local procedure Report(TempBlob: Codeunit "Temp Blob")
    var
        InStr: InStream;
        Content: Text;
    begin
        TempBlob.CreateInStream(InStr);
        InStr.ReadText(Content);
        Error('length %1: %2', TempBlob.Length(), Content);
    end;

    // The measured shape: InStream at its start, then a new OutStream, then CopyStream: the Blob holds its bytes twice.
    [Test]
    procedure InAtStart_ThenOut_Copy()
    var
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(TempBlob, 'abcdef');
        TempBlob.CreateInStream(InStr);
        TempBlob.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        if TempBlob.Length() <> 12 then
            Report(TempBlob);
    end;

    // Neighbor: the OutStream is created before the InStream.
    [Test]
    procedure OutFirst_ThenIn_Copy()
    var
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(TempBlob, 'abcdef');
        TempBlob.CreateOutStream(OutStr);
        TempBlob.CreateInStream(InStr);
        CopyStream(OutStr, InStr);
        Report(TempBlob);
    end;

    // Neighbor: the InStream was read from before the copy.
    [Test]
    procedure InReadPartly_ThenOut_Copy()
    var
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
        Part: Text;
    begin
        Fill(TempBlob, 'abcdef');
        TempBlob.CreateInStream(InStr);
        InStr.ReadText(Part, 2);
        TempBlob.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Report(TempBlob);
    end;

    // Neighbor: the OutStream wrote before the copy.
    [Test]
    procedure OutWritten_ThenCopy()
    var
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(TempBlob, 'abcdef');
        TempBlob.CreateInStream(InStr);
        TempBlob.CreateOutStream(OutStr);
        OutStr.WriteText('X');
        CopyStream(OutStr, InStr);
        Report(TempBlob);
    end;

    // Neighbor: CopyStream with a byte count.
    [Test]
    procedure InAtStart_ThenOut_CopyCount()
    var
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(TempBlob, 'abcdef');
        TempBlob.CreateInStream(InStr);
        TempBlob.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr, 3);
        Report(TempBlob);
    end;

    // Neighbor: an empty Blob.
    [Test]
    procedure EmptyBlob_Copy()
    var
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
    begin
        TempBlob.CreateInStream(InStr);
        TempBlob.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Report(TempBlob);
    end;

    // Neighbor: two different Blobs.
    [Test]
    procedure OtherBlob_Copy()
    var
        Source: Codeunit "Temp Blob";
        Target: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Source, 'abcdef');
        Fill(Target, 'xy');
        Source.CreateInStream(InStr);
        Target.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Report(Target);
    end;
}
