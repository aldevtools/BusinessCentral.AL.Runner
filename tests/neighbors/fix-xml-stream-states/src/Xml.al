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

    procedure ExpectText(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got [%1], expected [%2]', Actual, Expected);
    end;

    [TryFunction]
    procedure TryNode(N: XmlNode; var O: OutStream)
    begin
        N.WriteTo(O);
    end;

    [TryFunction]
    procedure TryElement(E: XmlElement; var O: OutStream)
    begin
        E.WriteTo(O);
    end;

    // Whether the WriteTo raised, and the length after it.
    procedure Outcome(Ok: Boolean; var T: Record "NXS Blob"): Text
    begin
        exit(Format(Ok) + ' ' + Format(Len(T)));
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
        U.Expect(U.Len(T), 39);
    end;

    [Test]
    procedure Utf8Stream()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O, TextEncoding::UTF8);
        asserterror U.Tree(U.Ch(1)).WriteTo(O);
        U.Expect(U.Len(T), 37);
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
        U.Expect(U.Len(T), -1); // Not reached: main refuses the WriteTo above.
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
        U.ExpectText(U.Outcome(U.TryNode(U.DocOf(E).AsXmlNode(), O), T), 'Yes 54');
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
        U.ExpectText(U.Outcome(U.TryElement(E, O), T), 'Yes 34');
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
        U.ExpectText(U.Outcome(U.TryElement(E, O), T), 'Yes 41');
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
        U.Expect(U.Len(T), -1); // Not reached: main refuses the WriteTo above.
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
        U.Expect(U.Len(T), 91);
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
        U.Expect(U.Len(T), 27);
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
        U.Expect(U.Len(T), 182);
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
        U.Expect(U.Len(T), 28);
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

    local procedure Options(Content: Text)
    var
        T: Record "NXS Blob";
        O: OutStream;
        I: InStream;
        D: XmlDocument;
        R: XmlReadOptions;
    begin
        T.B.CreateOutStream(O);
        O.WriteText(Content);
        T.B.CreateInStream(I);
        asserterror XmlDocument.ReadFrom(I, R, D);
    end;

    [Test]
    procedure OptionsStatement_WhitespaceOnly()
    begin
        Options('  ');
    end;

    [Test]
    procedure OptionsStatement_PlainText()
    begin
        Options('abc');
    end;

    [Test]
    procedure OptionsStatement_CommentOnly()
    begin
        Options('<!--c-->');
    end;

    // The measured rest: `<r>a</r>` read one byte into (XmlReadFromStreamStates.al:428 PartlyReadIntoXml_Statements).
    [Test]
    procedure OptionsStatement_PartlyRead()
    var
        T: Record "NXS Blob";
        O: OutStream;
        I: InStream;
        D: XmlDocument;
        R: XmlReadOptions;
        C: Char;
    begin
        T.B.CreateOutStream(O);
        O.WriteText('<r>a</r>');
        T.B.CreateInStream(I);
        I.Read(C);
        asserterror XmlDocument.ReadFrom(I, R, D);
        U.ExpectText(GetLastErrorText(), 'The following exception was encountered when processing XML data: ''Data at the root level is invalid. Line 1, position 1.'' at line 1 and position 1.');
    end;

    local procedure E9Value(Lead: Text): Text
    var
        T: Record "NXS Blob";
        I: InStream;
        D: XmlDocument;
    begin
        Bytes(T, Lead, '</r>', I);
        ClearLastError();
        if XmlDocument.ReadFrom(I, D) then
            exit('read');
        exit(GetLastErrorText());
    end;

    [Test]
    procedure E9_AfterRootLevelText_Value()
    begin
        U.ExpectText(E9Value('x<r>'), '');
    end;

    [Test]
    procedure E9_InAttribute_Value()
    begin
        U.ExpectText(E9Value('<r a="'), '');
    end;

    [Test]
    procedure E9_EmptyText_Value()
    begin
        U.ExpectText(E9Value('<r>'), '');
    end;

    [Test]
    procedure E9_Measured_Value()
    begin
        // XmlReadFromStreamEncodings.al:200 NoBom_NoDeclaration_Latin1Byte (corpus PR 1867).
        U.ExpectText(E9Value('<r>a'), 'The following exception was encountered when processing XML data: ''Invalid character in the given encoding. Line 1, position 5.'' at line 1 and position 5.');
    end;
}

// WriteTo(OutStream) through an XmlNode of the kinds 1867 did not measure that way (only an element and a text): each with a fresh
// stream and after WriteText('ab'), valid and with U+0001. 1 attribute, 2 comment, 3 CDATA, 4 processing instruction, 5 document.
codeunit 50235 "NXS Node Carriers"
{
    Subtype = Test;

    var
        U: Codeunit "NXS Util";

    local procedure NodeOf(Kind: Integer; P: Text): XmlNode
    begin
        case Kind of
            1:
                exit(XmlAttribute.Create('x', P).AsXmlNode());
            2:
                exit(XmlComment.Create(P).AsXmlNode());
            3:
                exit(XmlCData.Create(P).AsXmlNode());
            4:
                exit(XmlProcessingInstruction.Create('pi', P).AsXmlNode());
            5:
                exit(U.DocOf(U.Tree(P)).AsXmlNode());
        end;
    end;

    local procedure Run(Kind: Integer; Bad: Boolean; Prefix: Boolean): Text
    var
        T: Record "NXS Blob";
        O: OutStream;
        P: Text;
    begin
        P := 'ok';
        if Bad then
            P := U.Ch(1);
        T.B.CreateOutStream(O);
        if Prefix then
            O.WriteText('ab');
        exit(U.Outcome(U.TryNode(NodeOf(Kind, P), O), T));
    end;

    [Test]
    procedure Attribute_Fresh_Valid() begin U.ExpectText(Run(1, false, false), 'Yes 9'); end;
    [Test]
    procedure Attribute_Fresh_Bad() begin U.ExpectText(Run(1, true, false), 'Yes 8'); end;
    [Test]
    procedure Attribute_Prefix_Valid() begin U.ExpectText(Run(1, false, true), 'refused: main writes no XmlNode after bytes'); end;
    [Test]
    procedure Attribute_Prefix_Bad() begin U.ExpectText(Run(1, true, true), 'refused: main writes no XmlNode after bytes'); end;
    [Test]
    procedure Comment_Fresh_Valid() begin U.ExpectText(Run(2, false, false), 'Yes 12'); end;
    [Test]
    procedure Comment_Fresh_Bad() begin U.ExpectText(Run(2, true, false), 'No 11'); end;
    [Test]
    procedure Comment_Prefix_Valid() begin U.ExpectText(Run(2, false, true), 'refused: main writes no XmlNode after bytes'); end;
    [Test]
    procedure Comment_Prefix_Bad() begin U.ExpectText(Run(2, true, true), 'refused: main writes no XmlNode after bytes'); end;
    [Test]
    procedure CData_Fresh_Valid() begin U.ExpectText(Run(3, false, false), 'Yes 17'); end;
    [Test]
    procedure CData_Fresh_Bad() begin U.ExpectText(Run(3, true, false), 'Yes 16'); end;
    [Test]
    procedure CData_Prefix_Valid() begin U.ExpectText(Run(3, false, true), 'refused: main writes no XmlNode after bytes'); end;
    [Test]
    procedure CData_Prefix_Bad() begin U.ExpectText(Run(3, true, true), 'refused: main writes no XmlNode after bytes'); end;
    [Test]
    procedure Pi_Fresh_Valid() begin U.ExpectText(Run(4, false, false), 'Yes 12'); end;
    [Test]
    procedure Pi_Fresh_Bad() begin U.ExpectText(Run(4, true, false), 'Yes 11'); end;
    [Test]
    procedure Pi_Prefix_Valid() begin U.ExpectText(Run(4, false, true), 'refused: main writes no XmlNode after bytes'); end;
    [Test]
    procedure Pi_Prefix_Bad() begin U.ExpectText(Run(4, true, true), 'refused: main writes no XmlNode after bytes'); end;
    [Test]
    procedure Document_Fresh_Valid() begin U.ExpectText(Run(5, false, false), 'Yes 78'); end;
    [Test]
    procedure Document_Fresh_Bad() begin U.ExpectText(Run(5, true, false), 'No 77'); end;
    [Test]
    procedure Document_Prefix_Valid() begin U.ExpectText(Run(5, false, true), 'Yes 80'); end;
    [Test]
    procedure Document_Prefix_Bad() begin U.ExpectText(Run(5, true, true), 'No 79'); end;
    // The measured pairs, for the table: an element and a text through an XmlNode (forms 3 and 13).
    [Test]
    procedure ElementNode_Prefix_Valid()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        O.WriteText('ab');
        U.ExpectText(U.Outcome(U.TryNode(U.Tree('ok').AsXmlNode(), O), T), 'Yes 37');
    end;
}

// The places of a value with U+0001 that 77583 did not measure (H2), and the stream histories it did not (a WriteTo after a
// WriteTo, a second CreateOutStream on a Blob that holds bytes).
codeunit 50236 "NXS Places And Histories"
{
    Subtype = Test;

    var
        U: Codeunit "NXS Util";

    [Test]
    procedure ElementOwnAttribute_Fresh()
    var
        T: Record "NXS Blob";
        O: OutStream;
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.SetAttribute('x', U.Ch(1));
        T.B.CreateOutStream(O);
        U.ExpectText(U.Outcome(U.TryElement(E, O), T), 'Yes 14');
    end;

    [Test]
    procedure PiInElement_Fresh()
    var
        T: Record "NXS Blob";
        O: OutStream;
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.Add(XmlProcessingInstruction.Create('pi', U.Ch(1)));
        T.B.CreateOutStream(O);
        U.ExpectText(U.Outcome(U.TryElement(E, O), T), 'Yes 24');
    end;

    [Test]
    procedure PiOnItsOwn_Fresh()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        asserterror XmlProcessingInstruction.Create('pi', U.Ch(1)).WriteTo(O);
        // 77583 `pi` (XmlWriteToStreamWriters.al:245): after=8.
        U.Expect(U.Len(T), 8);
    end;

    // 77583 Cell (XmlWriteToStreamWriters.al:175-:186): the WriteTo that stopped, WriteText('z'), then a valid WriteTo.
    [Test]
    procedure StoppedThenTextThenValid()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        asserterror U.Tree(U.Ch(1)).WriteTo(O);
        O.WriteText('z');
        U.Tree('xoky').WriteTo(O);
        U.Expect(U.Len(T), 38);
    end;

    [Test]
    procedure StoppedAttributeThenStopped()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        asserterror XmlAttribute.Create('x', U.Ch(1)).WriteTo(O);
        asserterror XmlComment.Create(U.Ch(1)).WriteTo(O);
        U.Expect(U.Len(T), 11);
    end;

    [Test]
    procedure SecondCreateOutStream_OnBytes()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        O.WriteText('abcdefghij');
        T.B.CreateOutStream(O);
        XmlText.Create('ok').WriteTo(O);
        U.Expect(U.Len(T), 10);
    end;
}

// A WriteTo after a WriteTo into the same stream: main's write, refused where an earlier WriteTo wrote at the position
// (corpus PR 1867 measured no second WriteTo when this was written). In a codeunit of their own, so their refusals do not flag the
// tests after them.
codeunit 50237 "NXS Second WriteTo"
{
    Subtype = Test;

    var
        U: Codeunit "NXS Util";

    [Test]
    procedure TwoDocuments_SameStream()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.DocOf(U.Tree('ok')).WriteTo(O);
        U.DocOf(U.Tree('ok')).WriteTo(O);
        U.Expect(U.Len(T), 156);
    end;

    [Test]
    procedure TwoElements_SameStream()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.Tree('ok').WriteTo(O);
        U.Tree('ok').WriteTo(O);
        O.WriteText('z');
        U.Expect(U.Len(T), 77);
    end;

    [Test]
    procedure TwoAttributes_SameStream()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        XmlAttribute.Create('x', 'ok').WriteTo(O);
        XmlAttribute.Create('x', 'ok').WriteTo(O);
        // P97AttrWrite.al:236 WriteTo_OutStream_AppendsToStream: the second follows the first.
        U.Expect(U.Len(T), 12);
    end;

    [Test]
    procedure StoppedThenValid()
    var
        T: Record "NXS Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        asserterror U.Tree(U.Ch(1)).WriteTo(O);
        U.Tree('xoky').WriteTo(O);
        U.Expect(U.Len(T), 77);
    end;

    [Test]
    procedure OptionsWriteThenWriteTo()
    var
        T: Record "NXS Blob";
        O: OutStream;
        W: XmlWriteOptions;
    begin
        T.B.CreateOutStream(O);
        W.PreserveWhitespace(true);
        U.Tree('ok').WriteTo(W, O);
        XmlText.Create('ok').WriteTo(O);
        U.Expect(U.Len(T), -1); // Not reached: main refuses the WriteTo above.
    end;
}
