// The shapes next to GZipStream.Read and GZipStream.CopyTo(MemoryStream) (al-runner issue 10201): CopyTo(OutStream) as it was,
// arrays from each place an array comes from, a Read next to CopyTo(OutStream), where AL and another GZipStream find the streams afterwards,
// calls after a raise, an InStream created again, and every shape that refuses on purpose
// (Refused_*, at the end: not run on main and on the head).

dotnet
{
    assembly("mscorlib")
    {
        type("System.IO.MemoryStream"; NgzMemoryStream) { }
        type("System.IO.Stream"; NgzStream) { }
        type("System.Text.Encoding"; NgzEncoding) { }
        type("System.Byte[]"; NgzBytes) { }
    }
    assembly("System")
    {
        type("System.IO.Compression.GZipStream"; NgzGZipStream) { }
        type("System.IO.Compression.CompressionMode"; NgzCompressionMode) { }
    }
    assembly("System.Xml")
    {
        type("System.Xml.XmlDocument"; NgzXmlDocument) { }
    }
}

table 78630 "Neighbors GZip Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
        field(3; Picture; Media) { }
    }
    keys
    {
        key(PK; Id) { }
    }
}

query 78630 "Neighbors GZip Query"
{
    elements
    {
        dataitem(Row; "Neighbors GZip Blob")
        {
            column(Id; Id) { }
        }
    }
}

xmlport 78630 "Neighbors GZip Port"
{
    Direction = Export;
    schema
    {
        textelement(Rows)
        {
            tableelement(Row; "Neighbors GZip Blob")
            {
                fieldelement(Id; Row.Id) { }
            }
        }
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

    local procedure Again(var InS: InStream; var G: DotNet NgzGZipStream)
    var
        Mode: DotNet NgzCompressionMode;
    begin
        G := G.GZipStream(InS, Mode.Decompress);
    end;

    // The trailer of the gzip in Z as zeros.
    local procedure Damage(var Z: Record "Neighbors GZip Blob")
    var
        Copy: Record "Neighbors GZip Blob";
        InS: InStream;
        OutS: OutStream;
        B: Byte;
        i: Integer;
        Length: Integer;
    begin
        Length := Z.Data.Length();
        Z.Data.CreateInStream(InS);
        Copy.Data.CreateOutStream(OutS);
        for i := 1 to Length do begin
            InS.Read(B);
            if i > Length - 8 then
                B := 0;
            OutS.Write(B);
        end;
        Copy.Data.CreateInStream(InS);
        Clear(Z.Data);
        Z.Data.CreateOutStream(OutS);
        CopyStream(OutS, InS);
    end;

    // Z followed by what InS gives.
    local procedure Join(var Z: Record "Neighbors GZip Blob"; var Tail: InStream)
    var
        Both: Record "Neighbors GZip Blob";
        InS: InStream;
        OutS: OutStream;
    begin
        Both.Data.CreateOutStream(OutS);
        Z.Data.CreateInStream(InS);
        CopyStream(OutS, InS);
        CopyStream(OutS, Tail);
        Both.Data.CreateInStream(InS);
        Clear(Z.Data);
        Z.Data.CreateOutStream(OutS);
        CopyStream(OutS, InS);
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
    procedure CopyToOutStream_OutStreamCreatedOnTheBlobOnly()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        Z.Data.CreateOutStream(OutS);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), Pattern(40));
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
        asserterror G.CopyTo(OutS);
        Same(GetLastErrorCode(), 'DotNetInvoke:ObjectDisposed');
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
        Back.Data.CreateOutStream(OutS);
        OutS.WriteText('-----');
        G.CopyTo(OutS);
        Same(TextOf(Back), '-----' + Pattern(30));
    end;

    [Test]
    procedure CopyToOutStream_ALPositionStays()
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
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(Format(InS.Position) + Format(InS.EOS), '1' + Format(false));
        InS.Read(B);
        Same(Format(B = 31), Format(true));
    end;

    [Test]
    procedure CopyToOutStream_AnotherGZipStreamAfterIt()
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
        Again(InS, G);
        Clear(Back.Data);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), Pattern(30));
    end;

    [Test]
    procedure Read_AnotherGZipStreamAfterCopyToOutStream()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 30);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Again(InS, G);
        A := Encoding.UTF8.GetBytes('----------');
        Same(Format(G.Read(A, 0, 10)) + Encoding.UTF8.GetString(A), '10abcdefghij');
    end;

    [Test]
    procedure CopyToOutStream_ThenWriteText()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        OutS.WriteText('<<');
        G.CopyTo(OutS);
        OutS.WriteText('>');
        Same(TextOf(Back), '<<>bcdefghijkl');
    end;

    [Test]
    procedure CopyToOutStream_TwoIntoOneOutStream()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Back.Data.CreateOutStream(OutS);
        Fill(Z, 20);
        Open(Z, InS, G);
        G.CopyTo(OutS);
        Fill(Z, 11);
        Open(Z, InS, G);
        G.CopyTo(OutS);
        Same(TextOf(Back), Pattern(20));
    end;

    [Test]
    procedure CopyToOutStream_AfterItRaised()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 30);
        Damage(Z);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        asserterror G.CopyTo(OutS);
        asserterror G.CopyTo(OutS);
        Same(GetLastErrorCode(), 'DotNetInvoke:InvalidData');
    end;

    [Test]
    procedure Read_AfterCopyToOutStreamRaised()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        InS: InStream;
        OutS: OutStream;
        N: Integer;
    begin
        Fill(Z, 30);
        Damage(Z);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        asserterror G.CopyTo(OutS);
        A := Encoding.UTF8.GetBytes('----------');
        N := G.Read(A, 0, 0);
        asserterror G.Read(A, 0, 10);
        Same(Format(N) + GetLastErrorCode() + Encoding.UTF8.GetString(A), '0DotNetInvoke:InvalidData----------');
    end;

    [Test]
    procedure Read_CountZero_NoGZip()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        InS: InStream;
        OutS: OutStream;
    begin
        Z.Data.CreateOutStream(OutS);
        OutS.WriteText('This is not a gzip stream at all.');
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('----------');
        Same(Format(G.Read(A, 0, 0)), '0');
        asserterror G.Read(A, 0, 10);
        Same(GetLastErrorCode(), 'DotNetInvoke:InvalidData');
        Same(Format(G.Read(A, 0, 0)), '0');
    end;

    [Test]
    procedure Read_RaiseInASecondMember_FillsTheArray()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        InS: InStream;
        N: Integer;
    begin
        Fill(Z, 12);
        Fill(Back, 8);
        Damage(Back);
        Back.Data.CreateInStream(InS);
        Join(Z, InS);
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('--------------------');
        N := G.Read(A, 0, 20);
        A := Encoding.UTF8.GetBytes('--------------------');
        asserterror G.Read(A, 0, 20);
        Same(Format(N) + Encoding.UTF8.GetString(A), '12abcdefgh------------');
    end;

    [Test]
    procedure InStreamCreatedAgain_SameBlob()
    var
        Z: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        A: DotNet NgzBytes;
        InS: InStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        A := Encoding.UTF8.GetBytes('----------');
        Z.Data.CreateInStream(InS);
        G.Read(A, 0, 10);
        Same(Encoding.UTF8.GetString(A), 'abcdefghij');
    end;

    [Test]
    procedure InStreamCreatedAgain_SameBlob_AfterARead()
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
        Z.Data.CreateInStream(InS);
        G.Read(A, 0, 10);
        Same(Encoding.UTF8.GetString(A), 'klmnopqrst');
    end;

    [Test]
    procedure InStreamCreatedAgain_AnotherBlob()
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
        Fill(Back, 7);
        Back.Data.CreateInStream(InS);
        G.Read(A, 0, 10);
        Same(Encoding.UTF8.GetString(A), 'abcdefghij');
    end;

    [Test]
    procedure InStreamCreatedAgain_AnotherBlob_AfterARead()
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
        G.Read(A, 0, 10);
        Fill(Back, 7);
        Back.Data.CreateInStream(InS);
        G.Read(A, 0, 10);
        Same(Encoding.UTF8.GetString(A), 'klmnopqrst');
    end;

    [Test]
    procedure CopyToOutStream_InStreamCreatedAgainOnAnotherBlob()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        Fill(Back, 7);
        Back.Data.CreateInStream(InS);
        Clear(Back.Data);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), Pattern(40));
    end;

    [Test]
    procedure CopyToMemoryStream_Twice_SecondCopiesNothing()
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
        Same(Encoding.UTF8.GetString(M.ToArray()), Pattern(40));
    end;

    [Test]
    procedure Read_FirstStreamAfterASecondRead()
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
        Same(Encoding.UTF8.GetString(A), 'klmnopqrst');
    end;

    [Test]
    procedure CopyToOutStream_ThenJsonWriteTo()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        J: JsonObject;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        J.Add('a', 1);
        J.WriteTo(OutS);
        Same(TextOf(Back), '{"a":1}hijkl');
    end;

    [Test]
    procedure CopyToOutStream_ThenCopyStreamFromDotNet()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        M: DotNet NgzMemoryStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        M := M.MemoryStream(Encoding.UTF8.GetBytes('XY'));
        CopyStream(OutS, M);
        Same(TextOf(Back), 'XY');
    end;

    [Test]
    procedure CopyToOutStream_ThenCopyStreamToDotNet()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        M: DotNet NgzMemoryStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        M := M.MemoryStream();
        CopyStream(M, InS);
        Same(Format(M.Length = Z.Data.Length()), Format(true));
    end;

    [Test]
    procedure CopyToOutStream_ThenXmlReadFrom()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        X: XmlDocument;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(Format(XmlDocument.ReadFrom(InS, X)), Format(false));
    end;

    [Test]
    procedure CopyToOutStream_AfterPositionSet()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        InS.Position := 8;
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back) + Format(InS.Position), Pattern(40) + '8');
    end;

    [Test]
    procedure CopyToOutStream_AfterPositionSetAndEos()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        InS.Position := 8;
        if InS.EOS then;
        Back.Data.CreateOutStream(OutS);
        asserterror G.CopyTo(OutS);
        Same(GetLastErrorCode(), 'DotNetInvoke:InvalidData');
    end;

    [Test]
    procedure CopyToOutStream_AfterTheBlobWasWritten()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        Other: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        InS2: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 40);
        Fill(Other, 60);
        Open(Z, InS, G);
        Other.Data.CreateInStream(InS2);
        Z.Data.CreateOutStream(OutS);
        CopyStream(OutS, InS2);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(Format(Back.Data.HasValue()), Format(false));
    end;

    [Test]
    procedure CopyToOutStream_SecondStreamAfterTheFirstRaised()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        G2: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 40);
        Damage(Z);
        Open(Z, InS, G);
        Again(InS, G2);
        Back.Data.CreateOutStream(OutS);
        asserterror G.CopyTo(OutS);
        G2.CopyTo(OutS);
        Same(Format(Back.Data.HasValue()), Format(false));
    end;

    [Test]
    procedure CopyToOutStream_AnotherInStreamUsed()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        InS2: InStream;
        OutS: OutStream;
        B: Byte;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        Z.Data.CreateInStream(InS2);
        InS2.Read(B);
        Back.Data.CreateOutStream(OutS);
        asserterror G.CopyTo(OutS);
        Same(GetLastErrorCode(), 'DotNetInvoke:InvalidData');
    end;

    [Test]
    procedure CopyToOutStream_AnotherInStreamThenTheFirst()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        InS2: InStream;
        OutS: OutStream;
        B: Byte;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        Z.Data.CreateInStream(InS2);
        InS2.Read(B);
        if InS.EOS then;
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), Pattern(40));
    end;

    [Test]
    procedure CopyToOutStream_AnotherInStreamCopiedToDotNet()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        M: DotNet NgzMemoryStream;
        InS: InStream;
        InS2: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        Z.Data.CreateInStream(InS2);
        M := M.MemoryStream();
        CopyStream(M, InS2);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(Format(Back.Data.HasValue()), Format(false));
    end;

    [Test]
    procedure CopyToOutStream_CreatedAgainAndBlobUsed()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        Other: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
        B: Byte;
    begin
        Fill(Other, 7);
        Fill(Z, 40);
        Open(Z, InS, G);
        InS.Read(B);
        Other.Data.CreateInStream(InS);
        Back.Data.CreateOutStream(OutS);
        asserterror G.CopyTo(OutS);
        Same(GetLastErrorCode(), 'DotNetInvoke:InvalidData');
    end;

    [Test]
    procedure CopyToOutStream_AfterByteAndResetPosition()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
        B: Byte;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        InS.Read(B);
        InS.ResetPosition();
        Back.Data.CreateOutStream(OutS);
        asserterror G.CopyTo(OutS);
        Same(GetLastErrorCode(), 'DotNetInvoke:InvalidData');
    end;

    [Test]
    procedure CopyToOutStream_AfterTheBlobWasWrittenAndEos()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        Other: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        InS2: InStream;
        OutS: OutStream;
    begin
        Fill(Other, 60);
        Fill(Z, 40);
        Open(Z, InS, G);
        Other.Data.CreateInStream(InS2);
        Z.Data.CreateOutStream(OutS);
        CopyStream(OutS, InS2);
        if InS.EOS then;
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), Pattern(60));
    end;

    [Test]
    procedure CopyToOutStream_AfterATextIntoTheBlob()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 40);
        Open(Z, InS, G);
        Z.Data.CreateOutStream(OutS);
        OutS.WriteText('no');
        Back.Data.CreateOutStream(OutS);
        asserterror G.CopyTo(OutS);
        Same(GetLastErrorCode(), 'DotNetInvoke:InvalidData');
    end;

    [Test]
    procedure CopyToOutStream_ThenQueryXml_PositionStays()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Query.SaveAsXml(Query::"Neighbors GZip Query", OutS);
        OutS.WriteText('Z');
        Same(CopyStr(TextOf(Back), 1, 1), 'Z');
    end;

    [Test]
    procedure CopyToOutStream_ThenQueryJson()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        Rows: Query "Neighbors GZip Query";
        InS: InStream;
        OutS: OutStream;
    // No cell measures this writer after a copy: it goes on after the copied bytes, as on main.
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Rows.SaveAsJson(OutS);
        Same(CopyStr(TextOf(Back), 1, 12), Pattern(12));
    end;

    [Test]
    procedure CopyToOutStream_ThenXmlPort_PositionAtTheEnd()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        Last: Byte;
        Code: Integer;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Xmlport.Export(Xmlport::"Neighbors GZip Port", OutS);
        OutS.WriteText('Z');
        Back.Data.CreateInStream(InS);
        while not InS.EOS do
            InS.Read(Last);
        Code := Last;
        Same(Format(Code), Format(90));
    end;

    [Test]
    procedure CopyToOutStream_ThenXmlElement()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    // No cell measures this writer after a copy: it goes on after the copied bytes, as on main.
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        XmlElement.Create('a').WriteTo(OutS);
        Same(CopyStr(TextOf(Back), 1, 12), Pattern(12));
    end;

    [Test]
    procedure CopyToOutStream_ThenCopyStreamFromDotNet_Count()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        M: DotNet NgzMemoryStream;
        InS: InStream;
        OutS: OutStream;
    // No cell measures this writer after a copy: it goes on after the copied bytes, as on main.
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        M := M.MemoryStream(Encoding.UTF8.GetBytes('XY'));
        CopyStream(OutS, M, 1);
        Same(CopyStr(TextOf(Back), 1, 12), Pattern(12));
    end;

    [Test]
    procedure CopyToOutStream_ThenGZipCompress()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        Mode: DotNet NgzCompressionMode;
        InS: InStream;
        OutS: OutStream;
    // No cell measures this writer after a copy: it goes on after the copied bytes, as on main.
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        G := G.GZipStream(OutS, Mode.Compress);
        CopyStream(G, InS);
        G.Dispose();
        Same(CopyStr(TextOf(Back), 1, 12), Pattern(12));
    end;

    [Test]
    procedure CopyToOutStream_AfterMediaImport()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Picture.ImportStream(InS, 'x', 'text/plain');
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), '');
    end;

    [Test]
    procedure CopyToOutStream_AfterJsonReadFrom()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        J: JsonObject;
        InS: InStream;
        OutS: OutStream;
    begin
        Z.Data.CreateOutStream(OutS);
        OutS.WriteText('{"a":1}');
        Open(Z, InS, G);
        Same(Format(J.ReadFrom(InS)), Format(true));
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), '');
    end;

    [Test]
    procedure CopyToOutStream_AfterXmlReadFrom()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        X: XmlDocument;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Same(Format(XmlDocument.ReadFrom(InS, X)), Format(false));
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), '');
    end;

    [Test]
    procedure CopyToOutStream_AfterDotNetLoadedAnotherInStream()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        X: DotNet NgzXmlDocument;
        InS2: InStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Z.Data.CreateOutStream(OutS);
        OutS.WriteText('<a>b</a>');
        Open(Z, InS, G);
        Z.Data.CreateInStream(InS2);
        X := X.XmlDocument();
        X.Load(InS2);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), '');
    end;

    [Test]
    procedure CopyToOutStream_AfterBigTextRead()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        Big: BigText;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Big.Read(InS);
        Back.Data.CreateOutStream(OutS);
        asserterror G.CopyTo(OutS);
        Same(GetLastErrorCode(), 'DotNetInvoke:InvalidData');
    end;

    [Test]
    procedure CopyToOutStream_AfterAnEmptyText()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Z.Data.CreateOutStream(OutS);
        OutS.WriteText('');
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), Pattern(12));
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
    procedure Refused_ReadAfterAnotherGZipStreamWasMade()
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
        G.Read(A, 0, 10);
    end;

    [Test]
    procedure Refused_OutStreamToDotNetAfterCopyTo()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        M: DotNet NgzMemoryStream;
        InS: InStream;
        OutS: OutStream;
    // Main passes it; BC writes over the copied bytes ('XYcdefghijkl'), corpus PR 2641, GZipDotNet_CopyToOutStream_ThenDotNetWrites `argument [] []`.
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        M := M.MemoryStream(Encoding.UTF8.GetBytes('XY'));
        M.CopyTo(OutS);
        Same(TextOf(Back), 'abcdefghijklXY');
    end;

    [Test]
    procedure Refused_OutStreamIntoDotNetStreamAfterCopyTo()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        S: DotNet NgzStream;
        InS: InStream;
        OutS: OutStream;
    // Main passes it; BC writes over the copied bytes ('XYcdefghijkl'), corpus PR 2641, GZipDotNet_CopyToOutStream_ThenDotNetWrites `variable [] []`.
    begin
        Fill(Z, 12);
        Open(Z, InS, G);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        S := OutS;
        S.Write(Encoding.UTF8.GetBytes('XY'), 0, 2);
        Same(TextOf(Back), 'abcdefghijklXY');
    end;

    [Test]
    procedure Refused_CopyToOutStream_CreatedAgainAndBlobGone()
    var
        Z: Record "Neighbors GZip Blob";
        Back: Record "Neighbors GZip Blob";
        Other: Record "Neighbors GZip Blob";
        G: DotNet NgzGZipStream;
        InS: InStream;
        OutS: OutStream;
    // Main passes it: it reads the stream now in the variable. BC reads the one the GZipStream was made on, corpus PR 2641,
    // GZipDotNet_CopyToOutStream_AnotherInStreamOnTheBlob `other after`.
    begin
        Fill(Other, 7);
        Fill(Z, 40);
        Open(Z, InS, G);
        Other.Data.CreateInStream(InS);
        Clear(Z);
        Back.Data.CreateOutStream(OutS);
        G.CopyTo(OutS);
        Same(TextOf(Back), Pattern(7));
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
