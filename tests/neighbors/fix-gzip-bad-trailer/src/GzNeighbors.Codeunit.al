dotnet
{
    assembly("System")
    {
        type("System.IO.Compression.GZipStream"; NbGzGZipStream) { }
        type("System.IO.Compression.CompressionMode"; NbGzCompressionMode) { }
    }
}

codeunit 50160 "GZ Neighbor Helper"
{
    // a..z repeated, as the corpus's pattern data.
    procedure Pattern(N: Integer; var Blob: Codeunit "Temp Blob")
    var
        OutS: OutStream;
        Chunk: TextBuilder;
        ChunkText: Text;
        i: Integer;
    begin
        for i := 0 to 4095 do
            Chunk.Append(CopyStr('abcdefghijklmnopqrstuvwxyz', (i mod 26) + 1, 1));
        ChunkText := Chunk.ToText();
        Blob.CreateOutStream(OutS, TextEncoding::UTF8);
        for i := 1 to N div 4096 do
            OutS.WriteText(ChunkText);
        if N mod 4096 > 0 then
            OutS.WriteText(CopyStr(ChunkText, 1, N mod 4096));
    end;

    procedure Compress(Plain: Codeunit "Temp Blob"; var Packed: Codeunit "Temp Blob")
    var
        Compression: Codeunit "Data Compression";
        InS: InStream;
        OutS: OutStream;
    begin
        Plain.CreateInStream(InS);
        Packed.CreateOutStream(OutS);
        Compression.GZipCompress(InS, OutS);
    end;

    // Packed with byte Pos (1-based) set to Value; Extra bytes inserted after the 10 header bytes when Insert.
    procedure Patched(Packed: Codeunit "Temp Blob"; Pos: Integer; Value: Integer; var Target: Codeunit "Temp Blob")
    var
        InS: InStream;
        OutS: OutStream;
        B: Byte;
        i: Integer;
    begin
        Packed.CreateInStream(InS);
        Target.CreateOutStream(OutS);
        for i := 1 to Packed.Length() do begin
            InS.Read(B);
            if i = Pos then
                B := Value;
            OutS.Write(B);
        end;
    end;

    // The member with its CRC32 set to 0.
    procedure Crc0(Packed: Codeunit "Temp Blob"; var Target: Codeunit "Temp Blob")
    var
        A: Codeunit "Temp Blob";
        B: Codeunit "Temp Blob";
        C: Codeunit "Temp Blob";
        Len: Integer;
    begin
        Len := Packed.Length();
        Patched(Packed, Len - 7, 0, A);
        Patched(A, Len - 6, 0, B);
        Patched(B, Len - 5, 0, C);
        Patched(C, Len - 4, 0, Target);
    end;

    // The member with an FNAME field "a" (flag byte 8).
    procedure WithName(Packed: Codeunit "Temp Blob"; var Target: Codeunit "Temp Blob")
    var
        InS: InStream;
        OutS: OutStream;
        B: Byte;
        i: Integer;
    begin
        Packed.CreateInStream(InS);
        Target.CreateOutStream(OutS);
        for i := 1 to 10 do begin
            InS.Read(B);
            if i = 4 then
                B := 8;
            OutS.Write(B);
        end;
        B := 97;
        OutS.Write(B);
        B := 0;
        OutS.Write(B);
        CopyStream(OutS, InS);
    end;

    procedure Join(A: Codeunit "Temp Blob"; B: Codeunit "Temp Blob"; var Target: Codeunit "Temp Blob")
    var
        InS: InStream;
        OutS: OutStream;
    begin
        Target.CreateOutStream(OutS);
        A.CreateInStream(InS);
        CopyStream(OutS, InS);
        B.CreateInStream(InS);
        CopyStream(OutS, InS);
    end;

    procedure Bytes(Values: List of [Integer]; var Target: Codeunit "Temp Blob")
    var
        OutS: OutStream;
        V: Integer;
        B: Byte;
    begin
        Target.CreateOutStream(OutS);
        foreach V in Values do begin
            B := V;
            OutS.Write(B);
        end;
    end;

    [TryFunction]
    procedure TryDecompress(Packed: Codeunit "Temp Blob"; var Back: Codeunit "Temp Blob"; Skip: Integer; Prefill: Boolean)
    var
        Compression: Codeunit "Data Compression";
        InS: InStream;
        OutS: OutStream;
        B: Byte;
        i: Integer;
    begin
        Packed.CreateInStream(InS);
        for i := 1 to Skip do
            InS.Read(B);
        Back.CreateOutStream(OutS);
        if Prefill then
            OutS.WriteText('x');
        Compression.GZipDecompress(InS, OutS);
    end;

    [TryFunction]
    procedure TryCopyTo(Packed: Codeunit "Temp Blob"; var Back: Codeunit "Temp Blob"; BufferSize: Integer)
    var
        Unzip: DotNet NbGzGZipStream;
        Mode: DotNet NbGzCompressionMode;
        InS: InStream;
        OutS: OutStream;
    begin
        Packed.CreateInStream(InS);
        Back.CreateOutStream(OutS);
        Unzip := Unzip.GZipStream(InS, Mode.Decompress);
        Unzip.CopyTo(OutS, BufferSize);
    end;

    procedure Outcome(Ok: Boolean; Back: Codeunit "Temp Blob"): Text
    begin
        if Ok then
            exit('ok len=' + Format(Back.Length()));
        exit('error:' + GetLastErrorCode() + ' len=' + Format(Back.Length()));
    end;

    procedure Decompress(Packed: Codeunit "Temp Blob"; Skip: Integer; Prefill: Boolean): Text
    var
        Back: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        ClearLastError();
        Ok := TryDecompress(Packed, Back, Skip, Prefill);
        exit(Outcome(Ok, Back));
    end;

    procedure CopyTo(Packed: Codeunit "Temp Blob"; BufferSize: Integer): Text
    var
        Back: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        ClearLastError();
        Ok := TryCopyTo(Packed, Back, BufferSize);
        exit(Outcome(Ok, Back));
    end;

    procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    procedure Member(N: Integer; Bad: Boolean; var Packed: Codeunit "Temp Blob")
    var
        Plain: Codeunit "Temp Blob";
        Good: Codeunit "Temp Blob";
    begin
        Pattern(N, Plain);
        if not Bad then begin
            Compress(Plain, Packed);
            exit;
        end;
        Compress(Plain, Good);
        Crc0(Good, Packed);
    end;

    procedure LeadByte(Packed: Codeunit "Temp Blob"; var Target: Codeunit "Temp Blob")
    var
        Lead: Codeunit "Temp Blob";
        Values: List of [Integer];
    begin
        Values.Add(0);
        Bytes(Values, Lead);
        Join(Lead, Packed, Target);
    end;

    // A valid member of N bytes from Random(256) - 1: deflate cannot shrink them, so the member is longer than 131072 bytes
    // for N = 200000.
    procedure NoiseMember(N: Integer; var Packed: Codeunit "Temp Blob")
    var
        Plain: Codeunit "Temp Blob";
        OutS: OutStream;
        B: Byte;
        i: Integer;
    begin
        Randomize(7);
        Plain.CreateOutStream(OutS);
        for i := 1 to N do begin
            B := Random(256) - 1;
            OutS.Write(B);
        end;
        Compress(Plain, Packed);
    end;

    // An empty member (deflate 03 00, trailer of 8 zero bytes) with flag byte Flags; with Fhcrc a header CRC of 00 00.
    procedure EmptyMember(Flags: Integer; Fhcrc: Boolean; var Target: Codeunit "Temp Blob")
    var
        Values: List of [Integer];
        i: Integer;
    begin
        Values.Add(31);
        Values.Add(139);
        Values.Add(8);
        Values.Add(Flags);
        for i := 1 to 6 do
            Values.Add(0);
        if Fhcrc then begin
            Values.Add(0);
            Values.Add(0);
        end;
        Values.Add(3);
        Values.Add(0);
        for i := 1 to 8 do
            Values.Add(0);
        Bytes(Values, Target);
    end;

    // The first Count of the bytes B1 to B4.
    procedure Hex4(B1: Integer; B2: Integer; B3: Integer; B4: Integer; Count: Integer; var Target: Codeunit "Temp Blob")
    var
        Values: List of [Integer];
    begin
        Values.Add(B1);
        if Count > 1 then
            Values.Add(B2);
        if Count > 2 then
            Values.Add(B3);
        if Count > 3 then
            Values.Add(B4);
        Bytes(Values, Target);
    end;
}
