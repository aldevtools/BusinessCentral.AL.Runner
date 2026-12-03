// Neighbors of the XML stream states of corpus PR 1867 (al-runner issues 10094, 10084): WriteTo(OutStream) at the stream's
// position, what it keeps before a value with U+0001, and ReadFrom of streams main did not read.
table 50230 "NXS Blob" { fields { field(1; Id; Integer) { } field(2; B; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }

codeunit 50230 "NXS Util"
{
    procedure Ch(Code: Integer): Text
    var
        C: Text[1];
    begin
        C[1] := Code;
        exit(C);
    end;

    procedure Tree(Payload: Text) E: XmlElement
    begin
        E := XmlElement.Create('a');
        E.Add(XmlElement.Create('b', '', 'ok'));
        E.Add(XmlElement.Create('c', '', Payload));
    end;

    procedure DocOf(E: XmlElement) D: XmlDocument
    begin
        D := XmlDocument.Create();
        D.Add(E);
    end;

    procedure Len(var T: Record "NXS Blob"): Integer
    begin
        exit(T.B.Length());
    end;

    procedure Expect(Actual: Integer; Expected: Integer)
    begin
        if Actual <> Expected then
            Error('length %1, expected %2', Actual, Expected);
    end;
}

// The shapes 77583 measured: U+0001 into an empty OutStream made without an encoding. The bytes before the value stay, the
// byte order mark first (none for an attribute), then the Argument error.
codeunit 50231 "NXS Error Pinned"
{
    Subtype = Test;

    var
        U: Codeunit "NXS Util";

    [Test]
    procedure ElementText_Fresh()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        asserterror U.Tree(U.Ch(1)).WriteTo(O);
        U.Expect(U.Len(T), 26);
    end;

    [Test]
    procedure Comment_Fresh()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        asserterror XmlComment.Create(U.Ch(1)).WriteTo(O);
        U.Expect(U.Len(T), 7);
    end;

    [Test]
    procedure Attribute_Fresh()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        asserterror XmlAttribute.Create('x', U.Ch(1)).WriteTo(O);
        U.Expect(U.Len(T), 0);
    end;

    [Test]
    procedure DocumentText_Fresh()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        asserterror U.DocOf(U.Tree(U.Ch(1))).WriteTo(O);
        U.Expect(U.Len(T), 66);
    end;
}

// Facts the gate reads, each changed once: the result is the one of the base (no position rule).
codeunit 50232 "NXS Error Neighbors"
{
    Subtype = Test;

    var
        U: Codeunit "NXS Util";

    [Test]
    procedure OtherChar_U0002()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        asserterror U.Tree('x' + U.Ch(2) + 'y').WriteTo(O);
    end;

    [Test]
    procedure Utf8Stream()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O, TextEncoding::UTF8);
        asserterror U.Tree(U.Ch(1)).WriteTo(O);
    end;

    [Test]
    procedure StreamWithBytes()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        O.WriteText('ab');
        asserterror XmlComment.Create(U.Ch(1)).WriteTo(O);
    end;

    [Test]
    procedure RootAttribute_InDocument()
    var
        T: Record "NXS Blob";
        O: OutStream;
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.SetAttribute('x', U.Ch(1));
        T.B.CreateOutStream(O);
        asserterror U.DocOf(E).WriteTo(O);
    end;

    [Test]
    procedure SecondAttribute()
    var
        T: Record "NXS Blob";
        O: OutStream;
        E: XmlElement;
        C: XmlElement;
    begin
        E := XmlElement.Create('a');
        C := XmlElement.Create('c');
        C.SetAttribute('w', 'ok');
        C.SetAttribute('x', U.Ch(1));
        E.Add(C);
        T.B.CreateOutStream(O);
        asserterror E.WriteTo(O);
    end;

    [Test]
    procedure AttributeOfNamespacedElement()
    var
        T: Record "NXS Blob";
        O: OutStream;
        E: XmlElement;
        C: XmlElement;
    begin
        E := XmlElement.Create('a');
        C := XmlElement.Create('c', 'urn:a');
        C.SetAttribute('x', U.Ch(1));
        E.Add(C);
        T.B.CreateOutStream(O);
        asserterror E.WriteTo(O);
    end;

    [Test]
    procedure CommentBesideRoot()
    var
        T: Record "NXS Blob";
        O: OutStream;
        D: XmlDocument;
    begin
        D := U.DocOf(XmlElement.Create('r'));
        D.Add(XmlComment.Create(U.Ch(1)));
        T.B.CreateOutStream(O);
        asserterror D.WriteTo(O);
    end;

    [Test]
    procedure DocumentWithDeclaration()
    var
        T: Record "NXS Blob";
        O: OutStream;
        D: XmlDocument;
    begin
        D := U.DocOf(U.Tree(U.Ch(1)));
        D.SetDeclaration(XmlDeclaration.Create('1.0', 'utf-8', ''));
        T.B.CreateOutStream(O);
        asserterror D.WriteTo(O);
    end;

    [Test]
    procedure WithWriteOptions()
    var
        T: Record "NXS Blob";
        O: OutStream;
        W: XmlWriteOptions;
    begin
        T.B.CreateOutStream(O);
        W.PreserveWhitespace(false);
        if U.Tree(U.Ch(1)).WriteTo(W, O) then;
    end;
}

// Valid writes next to the measured ones.
codeunit 50233 "NXS Write Neighbors"
{
    Subtype = Test;

    var
        U: Codeunit "NXS Util";

    [Test]
    procedure Element_ThenWriteText()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.Tree('ok').WriteTo(O);
        O.WriteText('z');
        // XmlWriteToStreamWriters.al:442 Element_Prefixes (corpus PR 1867) 'prefix 0' with `ok` for `xoky`: 'z' lands on the first byte, 38 stay.
        U.Expect(U.Len(T), 38);
    end;

    [Test]
    procedure TwoDocuments_SameStream()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.DocOf(U.Tree('ok')).WriteTo(O);
        U.DocOf(U.Tree('ok')).WriteTo(O);
    end;

    [Test]
    procedure Utf16Declaration()
    var
        T: Record "NXS Blob";
        O: OutStream;
        D: XmlDocument;
    begin
        D := U.DocOf(U.Tree('ok'));
        D.SetDeclaration(XmlDeclaration.Create('1.0', 'utf-16', ''));
        T.B.CreateOutStream(O);
        D.WriteTo(O);
    end;

    [Test]
    procedure WithWriteOptions_Valid()
    var
        T: Record "NXS Blob";
        O: OutStream;
        W: XmlWriteOptions;
    begin
        T.B.CreateOutStream(O);
        W.PreserveWhitespace(true);
        U.Tree('ok').WriteTo(W, O);
    end;
}

// ReadFrom of streams next to the measured ones.
codeunit 50234 "NXS Read Neighbors"
{
    Subtype = Test;

    var
        U: Codeunit "NXS Util";

    [Test]
    procedure NeverOpened_Value()
    var
        I: InStream;
        D: XmlDocument;
    begin
        if XmlDocument.ReadFrom(I, D) then
            Error('read');
    end;

    [Test]
    procedure Cleared_Value()
    var
        T: Record "NXS Blob";
        O: OutStream;
        I: InStream;
        D: XmlDocument;
    begin
        T.B.CreateOutStream(O);
        O.WriteText('<r/>');
        T.B.CreateInStream(I);
        Clear(I);
        if XmlDocument.ReadFrom(I, D) then;
    end;

    local procedure Bytes(var T: Record "NXS Blob"; Lead: Text; Tail: Text; var I: InStream)
    var
        O: OutStream;
        B: Byte;
    begin
        T.B.CreateOutStream(O);
        O.WriteText(Lead);
        B := 233;
        O.Write(B);
        O.WriteText(Tail);
        T.B.CreateInStream(I);
    end;

    [Test]
    procedure E9_Line1_Value()
    var
        T: Record "NXS Blob";
        I: InStream;
        D: XmlDocument;
    begin
        Bytes(T, '<r>a', '</r>', I);
        if XmlDocument.ReadFrom(I, D) then
            Error('read');
    end;

    [Test]
    procedure E9_Line1_Statement()
    var
        T: Record "NXS Blob";
        I: InStream;
        D: XmlDocument;
    begin
        Bytes(T, '<r>a', '</r>', I);
        asserterror XmlDocument.ReadFrom(I, D);
    end;

    [Test]
    procedure E9_Line2_Value()
    var
        T: Record "NXS Blob";
        I: InStream;
        D: XmlDocument;
    begin
        Bytes(T, '<r>' + U.Ch(10) + 'a', '</r>', I);
        if XmlDocument.ReadFrom(I, D) then;
    end;

    [Test]
    procedure OptionsStatement_Empty()
    var
        T: Record "NXS Blob";
        O: OutStream;
        I: InStream;
        D: XmlDocument;
        R: XmlReadOptions;
    begin
        T.B.CreateOutStream(O);
        T.B.CreateInStream(I);
        asserterror XmlDocument.ReadFrom(I, R, D);
    end;
}
