// Neighbors of CopyStream from an InStream into an OutStream of the same Blob (corpus PR 1848 ImageHandlerScale.al:555 and
// the corpus probe ImageHandlerSelfCopy.al of al-runner issue 10021). A served shape checks what BC shows; a shape that keeps
// main's result reports the length and content it sees as its error text.
codeunit 72991 "NB10021 Self Copy"
{
    Subtype = Test;

    local procedure Fill(var Holder: Record "NB10021 Holder" temporary; Content: Text)
    var
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText(Content);
    end;

    local procedure Report(var Holder: Record "NB10021 Holder" temporary)
    var
        InStr: InStream;
        Content: Text;
    begin
        Holder.Data.CreateInStream(InStr);
        InStr.ReadText(Content);
        Error('length %1: %2', Holder.Data.Length(), Content);
    end;

    local procedure Check(var Holder: Record "NB10021 Holder" temporary; Expected: Text)
    var
        InStr: InStream;
        Content: Text;
    begin
        Holder.Data.CreateInStream(InStr);
        InStr.ReadText(Content);
        if (Content <> Expected) or (Holder.Data.Length() <> StrLen(Expected)) then
            Report(Holder);
    end;

    // The measured shape: InStream at its start, then a new OutStream, then CopyStream: the Blob holds its bytes twice.
    [Test]
    procedure InAtStart_ThenOut_Copy()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Check(Holder, 'abcdefabcdef');
    end;

    // Measured (ImageHandlerSelfCopy.al OutFirst_ThenIn_Copy): the OutStream is created before the InStream.
    [Test]
    procedure OutFirst_ThenIn_Copy()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateOutStream(OutStr);
        Holder.Data.CreateInStream(InStr);
        CopyStream(OutStr, InStr);
        Check(Holder, 'abcdefabcdef');
    end;

    // Measured but kept on main's result (ImageHandlerSelfCopy.al InRead_ThenOut_Copy doubles the bytes): the runtime does not
    // record whether the read came before the CreateOutStream.
    [Test]
    procedure InReadPartly_ThenOut_Copy()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
        Part: Text;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        InStr.ReadText(Part, 2);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Report(Holder);
    end;

    // Measured (ImageHandlerSelfCopy.al OutWritten_ThenCopy): the OutStream wrote before the copy; the copy reads from there.
    [Test]
    procedure OutWritten_ThenCopy()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('X');
        CopyStream(OutStr, InStr);
        Check(Holder, 'Xbcdefbcdef');
    end;

    // Measured (ImageHandlerSelfCopy.al CopyCount3): CopyStream with a byte count writes after the bytes it read.
    [Test]
    procedure InAtStart_ThenOut_CopyCount()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr, 3);
        Check(Holder, 'abcabc');
    end;

    // Neighbor, main's result: an empty Blob.
    [Test]
    procedure EmptyBlob_Copy()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Report(Holder);
    end;

    // Neighbor, main's result: two different Blobs.
    [Test]
    procedure OtherBlob_Copy()
    var
        Source: Record "NB10021 Holder" temporary;
        Target: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Source, 'abcdef');
        Fill(Target, 'xy');
        Source.Data.CreateInStream(InStr);
        Target.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Report(Target);
    end;

    // Neighbor, main's result: the InStream read from after the CreateOutStream.
    [Test]
    procedure InReadAfterOut_Copy()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
        Part: Text;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        InStr.ReadText(Part, 2);
        CopyStream(OutStr, InStr);
        Report(Holder);
    end;

    // Measured (ImageHandlerSelfCopy.al InAtStart_ThenOut_SizeBetween_Copy): an ImageHandler constructor between the
    // CreateOutStream and the copy.
    [Test]
    procedure InAtStart_ThenOut_SizeBetween_Copy()
    var
        Holder: Record "NB10021 Holder" temporary;
        Mgt: Codeunit "NB10021 Mgt";
        InStr: InStream;
        OutStr: OutStream;
        Width: Integer;
        Height: Integer;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        if not Mgt.GetImageSize(InStr, Width, Height) then
            Error('size: %1', GetLastErrorText());
        CopyStream(OutStr, InStr);
        Check(Holder, 'abcdefabcdef');
    end;

    // Neighbor, main's result: a second write to the OutStream before the copy.
    [Test]
    procedure OutWrittenTwice_ThenCopy()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('X');
        OutStr.WriteText('Y');
        CopyStream(OutStr, InStr);
        Report(Holder);
    end;
}
