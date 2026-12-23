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
        Binary(Log, 65, 0, 208, 253);
        Check(Log.Content.Length(), 4);
    end;

    // Binary content that ends in the mark's bytes: the position of a stream there is known.
    [Test]
    procedure BinaryMarkBytesAtEnd_Eos()
    var
        Log: Record "N Log" temporary;
        InStr: InStream;
    begin
        Binary(Log, 239, 183, 144);
        Log.Content.CreateInStream(InStr);
        if InStr.EOS() then
            Error('at end');
        Check(InStr.Position(), 1);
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
        Binary(Log, 97, 239, 183, 144, 98);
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

    // The source remembers the call stack text; the copy of its bytes holds a control byte (0x14 for the paragraph sign).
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
        SourceStr.WriteText('¶' + Collected());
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
        SourceStr.WriteText('¶' + Collected());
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
