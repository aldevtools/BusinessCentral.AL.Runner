table 50101 "N Log"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Content; Blob) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

codeunit 50100 "N Call Stack Mark"
{
    Subtype = Test;

    // Binary content that holds the bytes of the mark: its length is known.
    [Test]
    procedure BinaryUtf8MarkBytes_Length()
    var
        Log: Record "N Log" temporary;
        InStr: InStream;
    begin
        Binary(Log, 1, 2, 239, 183, 144, 3);
        Log.Content.CreateInStream(InStr);
        Check(InStr.Length(), 6);
        Check(Log.Content.Length(), 6);
    end;

    [Test]
    procedure BinaryOtherBytes_Length()
    var
        Log: Record "N Log" temporary;
    begin
        Binary(Log, 1, 2, 239, 183, 145, 3);
        Check(Log.Content.Length(), 6);
    end;

    [Test]
    procedure BinaryUtf16MarkUnit_Length()
    var
        Log: Record "N Log" temporary;
    begin
        Binary(Log, 1, 0, 208, 253);
        Check(Log.Content.Length(), 4);
    end;

    // The reporter's UTF-16 bytes: the letter A and the mark's unit.
    [Test]
    procedure BinaryUtf16LetterAndMarkUnit_Length()
    var
        Log: Record "N Log" temporary;
    begin
        Binary(Log, 65, 0, 208, 253);
        Check(Log.Content.Length(), 4);
    end;

    // Binary content that ends in the mark's bytes: the position of a stream there is known.
    [Test]
    procedure BinaryMarkBytesAtEnd_Eos()
    var
        Log: Record "N Log" temporary;
        InStr: InStream;
        First: Byte;
    begin
        Binary(Log, 1, 239, 183, 144);
        Log.Content.CreateInStream(InStr);
        InStr.Read(First);
        if InStr.EOS() then
            Error('at end');
        Check(InStr.Position(), 2);
    end;

    // The default encoding reads the three bytes as three characters, and the text written on is as long.
    [Test]
    procedure BinaryMarkBytes_ReadTextDefaultEncoding()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        InStr: InStream;
        OutStr: OutStream;
        Line: Text;
    begin
        Binary(Log, 1, 239, 183, 144, 98);
        Log.Content.CreateInStream(InStr);
        InStr.ReadText(Line);
        Check(StrLen(Line), 5);
        Target.Content.CreateOutStream(OutStr);
        OutStr.WriteText(Line);
        Check(Target.Content.Length(), 5);
    end;

    [Test]
    procedure BinaryMarkBytes_CopyStream_Length()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Binary(Log, 1, 2, 239, 183, 144, 3);
        Log.Content.CreateInStream(InStr);
        Target.Content.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Check(Target.Content.Length(), 6);
    end;

    // Content replaced by other content is no call stack text any more.
    [Test]
    procedure CallStack_ThenOverwrittenByBinary()
    var
        Log: Record "N Log" temporary;
    begin
        Written(Log, TextEncoding::MSDos);
        Clear(Log.Content);
        Binary(Log, 1, 2, 239, 183, 144, 3);
        Check(Log.Content.Length(), 6);
    end;

    // A call stack text stays refused on every route that carries its bytes.
    [Test]
    procedure CallStack_BlobLength()
    var
        Log: Record "N Log" temporary;
    begin
        Written(Log, TextEncoding::MSDos);
        Refused(Log.Content.Length());
    end;

    [Test]
    procedure CallStack_WindowsStream_InStreamLength()
    var
        Log: Record "N Log" temporary;
        InStr: InStream;
    begin
        Written(Log, TextEncoding::Windows);
        Log.Content.CreateInStream(InStr, TextEncoding::Windows);
        Refused(InStr.Length());
    end;

    [Test]
    procedure CallStack_Utf16_SecondInStream()
    var
        Log: Record "N Log" temporary;
        First: InStream;
        Second: InStream;
    begin
        Written(Log, TextEncoding::UTF16);
        Log.Content.CreateInStream(First, TextEncoding::UTF16);
        Log.Content.CreateInStream(Second, TextEncoding::UTF16);
        Refused(Second.Length());
    end;

    [Test]
    procedure CallStack_CopyStream()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Written(Log, TextEncoding::MSDos);
        Log.Content.CreateInStream(InStr);
        Target.Content.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CallStack_StoredRecord()
    var
        Log: Record "N Log";
        Read: Record "N Log";
    begin
        Written(Log, TextEncoding::MSDos);
        Log.Insert();
        Read.Get(Log."Entry No.");
        Read.CalcFields(Content);
        Refused(Read.Content.Length());
    end;

    [Test]
    procedure CallStack_RecordAssignment()
    var
        Log: Record "N Log" temporary;
        Copy: Record "N Log" temporary;
    begin
        Written(Log, TextEncoding::MSDos);
        Copy := Log;
        Refused(Copy.Content.Length());
    end;

    // The source remembers the call stack text; the copy of its bytes holds a control byte (0x01).
    [Test]
    procedure CallStack_CopyStream_ControlByte()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        InStr: InStream;
        OutStr: OutStream;
        SourceStr: OutStream;
    begin
        Log.Content.CreateOutStream(SourceStr);
        SourceStr.WriteText(Control() + Collected());
        Log.Content.CreateInStream(InStr);
        Target.Content.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CallStack_CopyStream_Count()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        InStr: InStream;
        OutStr: OutStream;
        SourceStr: OutStream;
    begin
        Log.Content.CreateOutStream(SourceStr);
        SourceStr.WriteText(Control() + Collected());
        Log.Content.CreateInStream(InStr);
        Target.Content.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr, 250);
        Refused(Target.Content.Length());
    end;

    // A text holding a call stack read back from a stream and written on stays refused.
    [Test]
    procedure CallStack_ReadThenWriteOn()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        InStr: InStream;
        OutStr: OutStream;
        All: Text;
    begin
        Written(Log, TextEncoding::MSDos);
        Log.Content.CreateInStream(InStr);
        InStr.Read(All);
        Target.Content.CreateOutStream(OutStr);
        OutStr.WriteText(All);
        Refused(Target.Content.Length());
    end;

    // Routes that carry the bytes alone: content that reads as text as a whole is a call stack text.
    [Test]
    procedure CallStack_ByteLoop_Length()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
    begin
        Written(Log, TextEncoding::MSDos);
        ByteLoop(Log, Target);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CallStack_ByteLoop_ReadText()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
    begin
        Written(Log, TextEncoding::MSDos);
        ByteLoop(Log, Target);
        ReadAllLines(Target);
    end;

    [Test]
    procedure CallStack_ByteLoop_ParagraphAndSection()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText('¶§' + Collected());
        ByteLoop(Log, Target);
        Refused(Target.Content.Length());
    end;

    // A Windows stream writes a-umlaut as one byte E4, which is no valid UTF-8.
    [Test]
    procedure CallStack_ByteLoop_WindowsUmlaut()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr, TextEncoding::Windows);
        OutStr.WriteText('ä' + Collected());
        ByteLoop(Log, Target);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CallStack_ByteLoop_Utf16_Length()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
    begin
        Written(Log, TextEncoding::UTF16);
        ByteLoop(Log, Target);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CallStack_File_Length()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
    begin
        Written(Log, TextEncoding::MSDos);
        FileRoundTrip(Log, Target);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CallStack_File_ReadText()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
    begin
        Written(Log, TextEncoding::MSDos);
        FileRoundTrip(Log, Target);
        ReadAllLines(Target);
    end;

    [Test]
    procedure CallStack_ControlByte_ReadText()
    var
        Log: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText(Control() + Collected());
        ReadAllLines(Log);
    end;

    [Test]
    procedure CallStack_ByteLoop_ControlByte_Length()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText(Control() + Collected());
        ByteLoop(Log, Target);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CallStack_ByteLoop_ControlByte_ReadText()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText(Control() + Collected());
        ByteLoop(Log, Target);
        ReadAllLines(Target);
    end;

    [Test]
    procedure CallStack_File_ControlByte_Length()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText(Control() + Collected());
        FileRoundTrip(Log, Target);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CallStack_File_ControlByte_ReadText()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText(Control() + Collected());
        FileRoundTrip(Log, Target);
        ReadAllLines(Target);
    end;

    // A call stack text with other characters directly before the mark, on routes that carry the bytes alone.
    [Test]
    procedure CallStack_ByteLoop_Frameless_Length()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText('Stack: ' + Frameless());
        ByteLoop(Log, Target);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CallStack_ByteLoop_Frameless_ReadText()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText('Stack: ' + Frameless());
        ByteLoop(Log, Target);
        ReadAllLines(Target);
    end;

    [Test]
    procedure CallStack_File_Frameless_Length()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText('Stack: ' + Frameless());
        FileRoundTrip(Log, Target);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CallStack_File_Frameless_ReadText()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText('Stack: ' + Frameless());
        FileRoundTrip(Log, Target);
        ReadAllLines(Target);
    end;

    [Test]
    procedure CallStack_ByteLoop_ReplacedBreaks_Length()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText(ReplacedBreaks());
        ByteLoop(Log, Target);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CallStack_ByteLoop_ReplacedBreaks_ReadText()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText(ReplacedBreaks());
        ByteLoop(Log, Target);
        ReadAllLines(Target);
    end;

    [Test]
    procedure CallStack_File_ReplacedBreaks_Length()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText(ReplacedBreaks());
        FileRoundTrip(Log, Target);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CallStack_File_ReplacedBreaks_ReadText()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.WriteText(ReplacedBreaks());
        FileRoundTrip(Log, Target);
        ReadAllLines(Target);
    end;

    // CopyStream of bytes that are a call stack text by themselves, behind bytes the target already holds.
    [Test]
    procedure CopyStream_BytesMark_BehindText()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Binary(Log, 239, 183, 144);
        Log.Content.CreateInStream(InStr);
        Target.Content.CreateOutStream(OutStr);
        OutStr.WriteText('x');
        CopyStream(OutStr, InStr);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CopyStream_BytesMark_BehindControl()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Binary(Log, 239, 183, 144);
        Log.Content.CreateInStream(InStr);
        Target.Content.CreateOutStream(OutStr);
        OutStr.WriteText(Control());
        CopyStream(OutStr, InStr);
        Refused(Target.Content.Length());
    end;

    [Test]
    procedure CopyStream_BytesMark_Utf16BehindText()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        TwoBytes(Log, 208, 253);
        Log.Content.CreateInStream(InStr);
        Target.Content.CreateOutStream(OutStr, TextEncoding::UTF16);
        OutStr.WriteText('x');
        CopyStream(OutStr, InStr);
        Refused(Target.Content.Length());
    end;

    // The source stream stands directly at the mark; a counted copy takes it.
    [Test]
    procedure CopyStream_BytesMark_FromTheMark_Count()
    var
        Log: Record "N Log" temporary;
        Target: Record "N Log" temporary;
        InStr: InStream;
        OutStr: OutStream;
        First: Byte;
    begin
        Binary(Log, 10, 239, 183, 144);
        Log.Content.CreateInStream(InStr);
        InStr.Read(First);
        Target.Content.CreateOutStream(OutStr);
        OutStr.WriteText(Control());
        CopyStream(OutStr, InStr, 3);
        Refused(Target.Content.Length());
    end;

    local procedure TwoBytes(var Log: Record "N Log" temporary; A: Byte; B: Byte)
    var
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.Write(A);
        OutStr.Write(B);
    end;

    // Raised in the frame the corpus has not measured: no tracked frame stands above the mark.
    local procedure Frameless(): Text
    begin
        exit("Hop-Frameless"());
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure "Hop-Frameless"(): Text
    var
        E: ErrorInfo;
        S: Text;
    begin
        E := ErrorInfo.Create('boom');
        E.Collectible := true;
        Error(E);
        foreach E in GetCollectedErrors(true) do
            S := E.Callstack();
        ClearCollectedErrors();
        exit(S);
    end;

    local procedure ReplacedBreaks(): Text
    begin
        exit("Hop-Replaced"());
    end;

    local procedure "Hop-Replaced"(): Text
    begin
        asserterror Raise();
        exit(GetLastErrorCallStack().Replace('\', ' | '));
    end;

    local procedure Raise()
    begin
        Error('boom');
    end;

    local procedure ByteLoop(var Source: Record "N Log" temporary; var Target: Record "N Log" temporary)
    var
        InStr: InStream;
        OutStr: OutStream;
        B: Byte;
    begin
        Source.Content.CreateInStream(InStr);
        Target.Content.CreateOutStream(OutStr);
        while InStr.Read(B) > 0 do
            OutStr.Write(B);
    end;

    local procedure FileRoundTrip(var Source: Record "N Log" temporary; var Target: Record "N Log" temporary)
    var
        F: File;
        InStr: InStream;
        FromFile: InStream;
        OutStr: OutStream;
        ToFile: OutStream;
        Name: Text;
    begin
        Name := 'n9584.bin';
        F.Create(Name);
        F.CreateOutStream(ToFile);
        Source.Content.CreateInStream(InStr);
        CopyStream(ToFile, InStr);
        F.Close();
        F.Open(Name);
        F.CreateInStream(FromFile);
        Target.Content.CreateOutStream(OutStr);
        CopyStream(OutStr, FromFile);
        F.Close();
    end;

    // The line that holds the untracked frames is as long as no one knows.
    local procedure ReadAllLines(var Log: Record "N Log" temporary)
    var
        InStr: InStream;
        Line: Text;
        Longest: Integer;
        I: Integer;
    begin
        Log.Content.CreateInStream(InStr);
        for I := 1 to 20 do begin
            InStr.ReadText(Line);
            if StrLen(Line) > Longest then
                Longest := StrLen(Line);
        end;
        Refused(Longest);
    end;

    local procedure Control(): Text
    var
        C: Char;
    begin
        C := 1;
        exit(Format(C));
    end;

    local procedure Binary(var Log: Record "N Log" temporary; A: Byte; B: Byte; C: Byte)
    var
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.Write(A);
        OutStr.Write(B);
        OutStr.Write(C);
    end;

    local procedure Binary(var Log: Record "N Log" temporary; A: Byte; B: Byte; C: Byte; D: Byte)
    var
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.Write(A);
        OutStr.Write(B);
        OutStr.Write(C);
        OutStr.Write(D);
    end;

    local procedure Binary(var Log: Record "N Log" temporary; A: Byte; B: Byte; C: Byte; D: Byte; E: Byte)
    var
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.Write(A);
        OutStr.Write(B);
        OutStr.Write(C);
        OutStr.Write(D);
        OutStr.Write(E);
    end;

    local procedure Binary(var Log: Record "N Log" temporary; A: Byte; B: Byte; C: Byte; D: Byte; E: Byte; F: Byte)
    var
        OutStr: OutStream;
    begin
        Log.Content.CreateOutStream(OutStr);
        OutStr.Write(A);
        OutStr.Write(B);
        OutStr.Write(C);
        OutStr.Write(D);
        OutStr.Write(E);
        OutStr.Write(F);
    end;

    local procedure Written(var Log: Record "N Log"; Encoding: TextEncoding)
    var
        OutStr: OutStream;
    begin
        Log."Entry No." := 1;
        Log.Content.CreateOutStream(OutStr, Encoding);
        OutStr.WriteText(Collected());
    end;

    local procedure Check(Actual: Integer; Expected: Integer)
    begin
        if Actual <> Expected then
            Error('%1 instead of %2', Actual, Expected);
    end;

    local procedure Refused(Length: Integer)
    begin
        Error('the length of a call stack text was answered: %1', Length);
    end;

    // The hyphen is a frame format the corpus has not measured: the call stack ends with the untracked mark.
    local procedure Collected(): Text
    begin
        exit("Hop-Collected"());
    end;

    local procedure "Hop-Collected"(): Text
    begin
        exit(CollectedMid());
    end;

    local procedure CollectedMid(): Text
    begin
        exit(CollectedRaw());
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectedRaw(): Text
    var
        E: ErrorInfo;
        S: Text;
    begin
        E := ErrorInfo.Create('boom');
        E.Collectible := true;
        Error(E);
        foreach E in GetCollectedErrors(true) do
            S := E.Callstack();
        ClearCollectedErrors();
        exit(S);
    end;
}
