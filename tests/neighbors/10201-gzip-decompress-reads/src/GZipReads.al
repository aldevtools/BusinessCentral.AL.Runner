// The shapes next to GZipStream.Read and GZipStream.CopyTo(MemoryStream) (al-runner issue 10201): CopyTo(OutStream) as it was,
// arrays from each place an array comes from, a Read next to CopyTo(OutStream), and every shape that refuses on purpose
// (Refused_*, at the end: not run on main and on the head).

dotnet
{
    assembly("mscorlib")
    {
        type("System.IO.MemoryStream"; NgzMemoryStream) { }
        type("System.Text.Encoding"; NgzEncoding) { }
        type("System.Byte[]"; NgzBytes) { }
    }
    assembly("System")
    {
        type("System.IO.Compression.GZipStream"; NgzGZipStream) { }
        type("System.IO.Compression.CompressionMode"; NgzCompressionMode) { }
    }
}

table 78630 "Neighbors GZip Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys
    {
        key(PK; Id) { }
    }
}

codeunit 78631 "Neighbors GZip Read Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Encoding: DotNet NgzEncoding;

    local procedure Pattern(N: Integer) Result: Text
    var
        i: Integer;
    begin
        for i := 0 to N - 1 do
            Result += Format('abcdefghijklmnopqrstuvwxyz'[i mod 26 + 1]);
    end;

    // The gzip of N pattern bytes.
    local procedure Fill(var Z: Record "Neighbors GZip Blob"; N: Integer)
    var
        Plain: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        Mode: DotNet NgzCompressionMode;
        InS: InStream;
        OutS: OutStream;
    begin
        Plain.Data.CreateOutStream(OutS);
        OutS.WriteText(Pattern(N));
        Plain.Data.CreateInStream(InS);
        Clear(Z.Data);
        Z.Data.CreateOutStream(OutS);
        G := G.GZipStream(OutS, Mode.Compress);
        CopyStream(G, InS);
        G.Dispose();
    end;

    local procedure Open(var Z: Record "Neighbors GZip Blob"; var InS: InStream; var G: DotNet NgzGZipStream)
    var
        Mode: DotNet NgzCompressionMode;
    begin
        Z.Data.CreateInStream(InS);
        G := G.GZipStream(InS, Mode.Decompress);
    end;

    local procedure TextOf(var From: Record "Neighbors GZip Blob") Result: Text
    var
        InS: InStream;
    begin
        From.Data.CreateInStream(InS);
        InS.ReadText(Result);
    end;

    local procedure CopyOut(var Z: Record "Neighbors GZip Blob"): Text
    var
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        exit(TextOf(Back));
    end;

    local procedure Same(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got [%1], expected [%2]', Actual, Expected);
    end;

    [Test]
    procedure CopyToOutStream_Whole()
    var
        Z: Record "Neighbors GZip Blob";
        Copied: Text;
    begin
        Fill(Z, 100);
        Copied := CopyOut(Z);
        Same(Copied, Pattern(100));
    end;

    [Test]
    procedure CopyToOutStream_BufferSizes()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 100);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS, 81920);
        Same(TextOf(Back), Pattern(100));
    end;

    [Test]
    procedure CopyToOutStream_Twice_SecondCopiesNothing()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 30);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), Pattern(30));
    end;

    [Test]
    procedure CopyToOutStream_AfterDispose()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 30);
        Open(Z, InS, G);
        G.Dispose();
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), Pattern(30));
    end;

    [Test]
    procedure CopyToOutStream_AfterResetPosition()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 30);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        InS.ResetPosition();
        G.CopyTo(OutS);
        Same(TextOf(Back), Pattern(30) + Pattern(30));
    end;

    [Test]
    procedure CopyToOutStream_AfterALReadToTheEnd()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
        B: Byte;
    begin
        Fill(Z, 30);
        Open(Z, InS, G);
        while not InS.EOS do
            InS.Read(B);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(Format(Back.Data.HasValue()), Format(false));
    end;

    [Test]
    procedure Read_ArrayOfGetBytes()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        InS: InStream;
        N: Integer;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('--------------------');
        N := G.Read(A, 5, 10);
        Same(Format(N) + Encoding.UTF8.GetString(A), '10-----abcdefghij-----');
    end;

    [Test]
    procedure Read_ArrayOfAMemoryStream()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        M: DotNet NgzMemoryStream;
        InS: InStream;
        N: Integer;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('--------------------');
        M := M.MemoryStream(A);
        A := M.ToArray();
        N := G.Read(A, 5, 10);
        Same(Format(N) + Encoding.UTF8.GetString(A), '10-----abcdefghij-----');
    end;

    [Test]
    procedure Read_ArrayDotNetAlreadyHolds()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        M: DotNet NgzMemoryStream;
        InS: InStream;
        N: Integer;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('----------');
        M := M.MemoryStream(A);
        N := G.Read(A, 0, 10);
        A := M.ToArray();
        Same(Format(N) + Encoding.UTF8.GetString(A), '10abcdefghij');
    end;

    [Test]
    procedure Read_InStreamOfABlobField_PositionStays()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        InS: InStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('----------');
        G.Read(A, 0, 10);
        Same(Format(InS.Position), '1');
    end;

    [Test]
    procedure Read_AfterCopyToOutStream()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('----------');
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(Format(G.Read(A, 0, 10)) + Encoding.UTF8.GetString(A), '0----------');
    end;

    [Test]
    procedure CopyToOutStream_AfterRead()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('----------');
        G.Read(A, 0, 10);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), CopyStr(Pattern(40), 11));
    end;

    [Test]
    procedure CopyToMemoryStream()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        M: DotNet NgzMemoryStream;
        InS: InStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        M := M.MemoryStream();
        G.CopyTo(M);
        Same(Encoding.UTF8.GetString(M.ToArray()) + Format(M.Position), Pattern(40) + '40');
    end;

    [Test]
    procedure CopyToMemoryStream_AfterALWrote()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        M: DotNet NgzMemoryStream;
        InS: InStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        M := M.MemoryStream();
        M.WriteByte(65);
        G.CopyTo(M, 4096);
        Same(Encoding.UTF8.GetString(M.ToArray()), 'A' + Pattern(40));
    end;

    [Test]
    procedure Read_CompressingStream_Raises()
    var
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        Mode: DotNet NgzCompressionMode;
        A: DotNet NgzBytes;
        OutS: OutStream;
    begin
        Back.Data.CreateOutStream(OutS);
        G := G.GZipStream(OutS, Mode.Compress);
        A := Encoding.UTF8.GetBytes('----------');
        asserterror G.Read(A, 0, 10);
        Same(GetLastErrorCode(), 'DotNetInvoke:InvalidOperation');
    end;

    [Test]
    procedure Refused_ALPositionBetweenReads()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        InS: InStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('----------');
        G.Read(A, 0, 10);
        Same(Format(InS.Position), '1');
        G.Read(A, 0, 10);
    end;

    [Test]
    procedure Refused_BlobWrittenBeforeRead()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('----------');
        Z.Data.CreateOutStream(OutS);
        OutS.WriteText('x');
        G.Read(A, 0, 10);
    end;

    [Test]
    procedure Refused_InStreamCreatedAgain()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        InS: InStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('----------');
        Fill(Back, 40);
        Back.Data.CreateInStream(InS);
        G.Read(A, 0, 10);
    end;

    [Test]
    procedure Refused_FirstStreamAfterASecondRead()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        G2: DotNet NgzGZipStream;
        Mode: DotNet NgzCompressionMode;
        A: DotNet NgzBytes;
        InS: InStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('----------');
        G.Read(A, 0, 10);
        G2 := G2.GZipStream(InS, Mode.Decompress);
        G2.Read(A, 0, 10);
        G.Read(A, 0, 10);
    end;

    [Test]
    procedure Refused_TwoFaults()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        InS: InStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('----------');
        G.Read(A, -1, -1);
    end;

    [Test]
    procedure Refused_SecondCopyToMemoryStream()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        M: DotNet NgzMemoryStream;
        InS: InStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        M := M.MemoryStream();
        G.CopyTo(M);
        G.CopyTo(M);
    end;

    [Test]
    procedure Refused_BufferSize1000()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        M: DotNet NgzMemoryStream;
        InS: InStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        M := M.MemoryStream();
        G.CopyTo(M, 1000);
    end;

    [Test]
    procedure Refused_CompressingStream_CopyToOutStream()
    var
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        Mode: DotNet NgzCompressionMode;
        OutS: OutStream;
    begin
        Back.Data.CreateOutStream(OutS);
        G := G.GZipStream(OutS, Mode.Compress);
        G.CopyTo(OutS);
    end;
}
