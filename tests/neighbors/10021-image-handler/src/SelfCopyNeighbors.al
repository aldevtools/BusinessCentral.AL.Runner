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

    // Measured (ImageHandlerSelfCopy.al InRead_ThenOut_Copy): a read before the CreateOutStream does not move the shared position.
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
        Check(Holder, 'abcdefabcdef');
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

    // Neighbor, main's result (the same as the shared position gives): an empty Blob.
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

    // Measured (ImageHandlerSelfCopy.al OutCreated_InRead_ThenCopy): a read of the InStream does not move the shared position.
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
        Check(Holder, 'abcdefabcdef');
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

    // Measured (ImageHandlerSelfCopy.al OutWrittenTwice_ThenCopy): two writes before the copy; the copy reads from where they ended.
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
        Check(Holder, 'XYcdefcdef');
    end;

    // Measured (ImageHandlerSelfCopy.al OutWritten_ThenCopyCount3): a write, then the byte-count form reads from where it ended.
    [Test]
    procedure OutWritten_ThenCopyCount()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('X');
        CopyStream(OutStr, InStr, 3);
        Check(Holder, 'Xbcdbcd');
    end;

    // Measured (ImageHandlerSelfCopy.al InRead_CopyCount3): a read before the CreateOutStream, then the byte-count form.
    [Test]
    procedure InReadPartly_ThenOut_CopyCount()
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
        CopyStream(OutStr, InStr, 3);
        Check(Holder, 'abcabc');
    end;

    // Measured (ImageHandlerSelfCopy.al OutWritten_ThenInCreated_Copy): the InStream created after a write to the new OutStream.
    [Test]
    procedure InCreatedAfterWrite_Copy()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('X');
        Holder.Data.CreateInStream(InStr);
        CopyStream(OutStr, InStr);
        Check(Holder, 'Xbcdefbcdef');
    end;

    // Measured (ImageHandlerSelfCopy.al OutJsonWriteTo_ThenCopy): a JSON WriteTo puts the shared position back at the start.
    [Test]
    procedure JsonWriteTo_ThenCopy()
    var
        Holder: Record "NB10021 Holder" temporary;
        Json: JsonObject;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        Json.WriteTo(OutStr);
        CopyStream(OutStr, InStr);
        Check(Holder, '{}cdef{}cdef');
    end;

    // Measured (ImageHandlerSelfCopy.al OutCreated_InEos_ThenCopy): an EOS check of the InStream after the CreateOutStream.
    [Test]
    procedure InEosAfterOut_Copy()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        if InStr.EOS() then
            Error('at the end');
        CopyStream(OutStr, InStr);
        Check(Holder, 'abcdefabcdef');
    end;

    // Measured (ImageHandlerSelfCopy.al OutCreated_CopyTwice): a second copy into the same Blob adds nothing.
    [Test]
    procedure CopyTwice()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        CopyStream(OutStr, InStr);
        Check(Holder, 'abcdefabcdef');
    end;

    // Measured (ImageHandlerSelfCopy.al OutCreated_InCopiedElsewhere_ThenCopy): a copy of the InStream into another Blob first.
    [Test]
    procedure InCopiedElsewhere_ThenCopy()
    var
        Holder: Record "NB10021 Holder" temporary;
        Other: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
        OtherOut: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        Other.Data.CreateOutStream(OtherOut);
        CopyStream(OtherOut, InStr);
        if Other.Data.Length() <> 6 then
            Error('other length %1', Other.Data.Length());
        CopyStream(OutStr, InStr);
        Check(Holder, 'abcdefabcdef');
    end;

    // Measured (ImageHandlerSelfCopy.al CopyCount40_MoreThanHeld): a count past what the Blob holds, from position 0, writes the
    // bytes after them, then errors.
    [Test]
    procedure CopyCountPastEnd_Error()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        asserterror CopyStream(OutStr, InStr, 10);
        if GetLastErrorText() <> 'An invalid length 10 was specified in stream function. 6 was expected.' then
            Error('error: %1', GetLastErrorText());
        Check(Holder, 'abcdefabcdef');
    end;

    // Measured (ImageHandlerSelfCopy.al OutWritten_CopyCount40_MoreThanHeld): a count past what the Blob holds after a write
    // (position 1): the copy writes the 5 bytes from 1 after the end, then errors.
    [Test]
    procedure OutWritten_CopyCountPastEnd()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('X');
        asserterror CopyStream(OutStr, InStr, 10);
        if GetLastErrorText() <> 'An invalid length 10 was specified in stream function. 5 was expected.' then
            Error('error: %1', GetLastErrorText());
        Check(Holder, 'Xbcdefbcdef');
    end;

    // Measured (ImageHandlerSelfCopy.al OutXmlWriteTo_ThenCopy): an XML document WriteTo (48 bytes with its mark and
    // declaration, over all the Blob held) leaves the shared position at 0: the copy writes the XML a second time.
    [Test]
    procedure XmlWriteTo_ThenCopy()
    var
        Holder: Record "NB10021 Holder" temporary;
        Doc: XmlDocument;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        XmlDocument.ReadFrom('<a/>', Doc);
        Doc.WriteTo(OutStr);
        CopyStream(OutStr, InStr);
        if Holder.Data.Length() <> 96 then
            Report(Holder);
    end;

}
