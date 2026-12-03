table 50290 "NXR Blob" { fields { field(1; Id; Integer) { } field(2; B; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }

codeunit 50290 "NXR Util"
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

    procedure Declared(Encoding: Text; E: XmlElement) D: XmlDocument
    begin
        D := XmlDocument.Create();
        D.SetDeclaration(XmlDeclaration.Create('1.0', Encoding, ''));
        D.Add(E);
    end;

    procedure PiFirst(PiValue: Text; E: XmlElement) D: XmlDocument
    begin
        D := XmlDocument.Create();
        D.Add(XmlProcessingInstruction.Create('pi', PiValue));
        D.Add(E);
    end;

    procedure Len(var T: Record "NXR Blob"): Integer
    begin
        exit(T.B.Length());
    end;

    procedure ExpectText(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got [%1], expected [%2]', Actual, Expected);
    end;

    // Whether the WriteTo raised, and the length after it.
    procedure Outcome(Ok: Boolean; var T: Record "NXR Blob"): Text
    begin
        exit(Format(Ok) + ' ' + Format(Len(T)));
    end;

    [TryFunction]
    procedure TryText(X: XmlText; var O: OutStream)
    begin
        X.WriteTo(O);
    end;

    [TryFunction]
    procedure TryNode(N: XmlNode; var O: OutStream)
    begin
        N.WriteTo(O);
    end;

    [TryFunction]
    procedure TryDoc(D: XmlDocument; var O: OutStream)
    begin
        D.WriteTo(O);
    end;

    // The answer of XmlDocument.ReadFrom of `Lead`, the byte E9, then `Tail`, and the last error.
    procedure ReadE9(Lead: Text; Tail: Text): Text
    var
        T: Record "NXR Blob";
        O: OutStream;
        I: InStream;
        D: XmlDocument;
        B: Byte;
        Ok: Boolean;
    begin
        T.B.CreateOutStream(O);
        O.WriteText(Lead);
        B := 233;
        O.Write(B);
        O.WriteText(Tail);
        T.B.CreateInStream(I);
        ClearLastError();
        Ok := XmlDocument.ReadFrom(I, D);
        exit(Format(Ok) + ' [' + GetLastErrorText() + ']');
    end;
}

// The bytes an XmlText keeps when it stops at its first character (review round 2, H1).
codeunit 50291 "NXR Kept Mark"
{
    Subtype = Test;

    var
        U: Codeunit "NXR Util";

    // 77583 `xmltext` (XmlWriteToStreamWriters.al:224): after=3 z=3.
    [Test]
    procedure XmlText_Fresh_Bad()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.ExpectText(U.Outcome(U.TryText(XmlText.Create('x' + U.Ch(1) + 'y'), O), T), 'No 3');
        O.WriteText('z');
        U.ExpectText(Format(U.Len(T)), '3');
    end;

    // 77583 `textnode` (:230): after=3 z=3.
    [Test]
    procedure TextNode_Fresh_Bad()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.ExpectText(U.Outcome(U.TryNode(XmlText.Create('x' + U.Ch(1) + 'y').AsXmlNode(), O), T), 'No 3');
        O.WriteText('z');
        U.ExpectText(Format(U.Len(T)), '3');
    end;
}

// Two WriteTo calls of a pair 77587 did not measure: main's result (review round 2, H2 and H4).
codeunit 50292 "NXR Unmeasured Pairs"
{
    Subtype = Test;

    var
        U: Codeunit "NXR Util";

    [Test]
    procedure CommentThenElement()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        XmlComment.Create('one').WriteTo(O);
        U.Tree('two').WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '39');
        O.WriteText('z');
        U.ExpectText(Format(U.Len(T)), '40');
    end;

    [Test]
    procedure CommentThenElementThenElement()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        XmlComment.Create('one').WriteTo(O);
        U.Tree('two').WriteTo(O);
        U.Tree('two').WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '78');
    end;

    [Test]
    procedure AttributeThenComment()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        XmlAttribute.Create('x', 'one').WriteTo(O);
        XmlComment.Create('two').WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '13');
        O.WriteText('z');
        U.ExpectText(Format(U.Len(T)), '13');
    end;

    [Test]
    procedure AttributeThenDocument()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        XmlAttribute.Create('x', 'one').WriteTo(O);
        U.DocOf(U.Tree('two')).WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '79');
        O.WriteText('z');
        U.ExpectText(Format(U.Len(T)), '80');
    end;

    [Test]
    procedure DeclaredDocThenElement()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.Declared('utf-8', U.Tree('one')).WriteTo(O);
        U.Tree('two').WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '132');
        O.WriteText('z');
        U.ExpectText(Format(U.Len(T)), '133');
    end;

    [Test]
    procedure NodeDocThenNodeDoc()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.DocOf(U.Tree('one')).AsXmlNode().WriteTo(O);
        U.DocOf(U.Tree('two')).AsXmlNode().WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '158');
    end;

    [Test]
    procedure NodeElementThenElement()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.Tree('one').AsXmlNode().WriteTo(O);
        U.Tree('two').WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '78');
    end;

    [Test]
    procedure TextThenComment()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        XmlText.Create('one').WriteTo(O);
        XmlComment.Create('two').WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '13');
    end;

    [Test]
    procedure CommentNodeThenComment()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        XmlComment.Create('one').AsXmlNode().WriteTo(O);
        XmlComment.Create('two').WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '13');
    end;
}

// Documents through an XmlNode that 77586 did not measure (review round 2, H5): main's result.
codeunit 50293 "NXR Node Documents"
{
    Subtype = Test;

    var
        U: Codeunit "NXR Util";

    [Test]
    procedure DeclaredDocNode_Fresh_ThenText()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.Declared('utf-8', U.Tree('ok')).AsXmlNode().WriteTo(O);
        O.WriteText('z');
        U.ExpectText(Format(U.Len(T)), '93');
    end;

    [Test]
    procedure Latin1DocNode_Fresh()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.Declared('iso-8859-1', U.Tree('ok')).AsXmlNode().WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '0');
    end;

    [Test]
    procedure PiFirstDocNode_Fresh()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.PiFirst('ok', U.Tree('ok')).AsXmlNode().WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '0');
    end;
}

// U+0001 in places of a tree 77586 did not measure (review round 2, H6 and H7): main's result.
codeunit 50294 "NXR Unmeasured Places"
{
    Subtype = Test;

    var
        U: Codeunit "NXR Util";

    [Test]
    procedure PiFirstDoc_RootAttr_Bad()
    var
        T: Record "NXR Blob";
        O: OutStream;
        E: XmlElement;
    begin
        E := XmlElement.Create('a');
        E.SetAttribute('x', U.Ch(1));
        T.B.CreateOutStream(O);
        U.ExpectText(U.Outcome(U.TryDoc(U.PiFirst('ok', E), O), T), 'No 0');
    end;

    [Test]
    procedure PiFirstDoc_RootText_Bad()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.ExpectText(U.Outcome(U.TryDoc(U.PiFirst('ok', XmlElement.Create('a', '', U.Ch(1))), O), T), 'No 0');
    end;

    [Test]
    procedure PiLevel2_Bad()
    var
        T: Record "NXR Blob";
        O: OutStream;
        E: XmlElement;
        B: XmlElement;
    begin
        B := XmlElement.Create('b');
        B.Add(XmlProcessingInstruction.Create('pi', U.Ch(1)));
        E := XmlElement.Create('a');
        E.Add(B);
        T.B.CreateOutStream(O);
        U.ExpectText(U.Outcome(U.TryNode(E.AsXmlNode(), O), T), 'Yes 41');
    end;

    [Test]
    procedure PiAfterText_Bad()
    var
        T: Record "NXR Blob";
        O: OutStream;
        E: XmlElement;
    begin
        E := XmlElement.Create('a');
        E.Add(XmlText.Create('t'));
        E.Add(XmlProcessingInstruction.Create('pi', U.Ch(1)));
        T.B.CreateOutStream(O);
        U.ExpectText(U.Outcome(U.TryNode(E.AsXmlNode(), O), T), 'Yes 19');
    end;
}

// The bytes after E9 when `x` or `x<r>` comes before it (review round 2, H8): only the measured byte strings.
codeunit 50295 "NXR E9 Tails"
{
    Subtype = Test;

    var
        U: Codeunit "NXR Util";

    [Test]
    procedure E9_X_ThenTail()
    begin
        U.ExpectText(U.ReadE9('x', '</r>'), 'No []');
    end;

    [Test]
    procedure E9_XR_Last()
    begin
        U.ExpectText(U.ReadE9('x<r>', ''), 'No []');
    end;

    // XmlReadFromStreamBeforeE9.al:127 `text only`.
    [Test]
    procedure E9_X_Last()
    begin
        U.ExpectText(U.ReadE9('x', ''), 'No [The following exception was encountered when processing XML data: ''Data at the root level is invalid. Line 1, position 1.'' at line 1 and position 1.]');
    end;
}

// Shapes head refuses: main's state is not there (review round 2, H3).
codeunit 50296 "NXR Refused"
{
    Subtype = Test;

    var
        U: Codeunit "NXR Util";

    [Test]
    procedure StoppedThenValid_NoText()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        asserterror U.Tree(U.Ch(1)).WriteTo(O);
        U.Tree('xoky').WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '77');
    end;
}

// A text, comment, CDATA or processing instruction that stopped at U+0001 in an empty stream, then a valid WriteTo with
// nothing between: main's write on main's state (orchestrator decision, fix round 3). The bytes show main's tail stays.
codeunit 50297 "NXR Stopped Then Main"
{
    Subtype = Test;

    var
        U: Codeunit "NXR Util";

    local procedure Hex(var T: Record "NXR Blob"): Text
    var
        I: InStream;
        B: Byte;
        S: Text;
        D: Text;
    begin
        D := '0123456789ABCDEF';
        T.B.CreateInStream(I);
        while not I.EOS() do begin
            I.Read(B);
            S += CopyStr(D, B div 16 + 1, 1) + CopyStr(D, B mod 16 + 1, 1);
        end;
        exit(S);
    end;

    [Test]
    procedure CommentStoppedThenValid_NoText()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        if U.TryNode(XmlComment.Create('x' + U.Ch(1) + 'y').AsXmlNode(), O) then;
        XmlComment.Create('two').WriteTo(O);
        U.ExpectText(Hex(T), 'EFBBBF3C212D2D74776F2D2D3E');
    end;

    [Test]
    procedure CommentStoppedThenShortText()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        if U.TryNode(XmlComment.Create('x' + U.Ch(1) + 'y').AsXmlNode(), O) then;
        XmlText.Create('a').WriteTo(O);
        U.ExpectText(Hex(T), 'EFBBBF61212D2D7801792D2D3E');
    end;

    [Test]
    procedure TextStoppedThenComment()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        if U.TryNode(XmlText.Create('x' + U.Ch(1) + 'y').AsXmlNode(), O) then;
        XmlComment.Create('two').WriteTo(O);
        U.ExpectText(Hex(T), 'EFBBBF3C212D2D74776F2D2D3E');
    end;

    [Test]
    procedure CDataStoppedThenShortPi()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        if U.TryNode(XmlCData.Create('x' + U.Ch(1) + 'y').AsXmlNode(), O) then;
        XmlProcessingInstruction.Create('p', '').WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '18');
        U.ExpectText(CopyStr(Hex(T), 1, 16), 'EFBBBF3C3F703F3E');
    end;

    [Test]
    procedure PiStoppedThenElement()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        if U.TryNode(XmlProcessingInstruction.Create('p', 'x' + U.Ch(1) + 'y').AsXmlNode(), O) then;
        U.Tree('xoky').WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '40');
    end;
}

codeunit 50298 "NXR Refused Prefix"
{
    Subtype = Test;

    var
        U: Codeunit "NXR Util";

    [Test]
    procedure PrefixThenTwoElements()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        O.WriteText('abc');
        U.Tree('one').WriteTo(O);
        U.Tree('two').WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '78');
    end;
}

// A PI-first document stopped in its instruction, WriteText, then a document with a declaration (review round 2, H4).
codeunit 50299 "NXR Doc Forms"
{
    Subtype = Test;

    var
        U: Codeunit "NXR Util";

    [Test]
    procedure PiFirstValid_Fresh()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        U.PiFirst('ok', U.Tree('ok')).WriteTo(O);
        O.WriteText('z');
        U.ExpectText(Format(U.Len(T)), '89');
    end;

    [Test]
    procedure PiFirstStopped_Text_DeclaredValid()
    var
        T: Record "NXR Blob";
        O: OutStream;
    begin
        T.B.CreateOutStream(O);
        asserterror U.PiFirst(U.Ch(1), U.Tree('ok')).WriteTo(O);
        O.WriteText('z');
        U.Declared('utf-8', U.Tree('ok')).WriteTo(O);
        U.ExpectText(Format(U.Len(T)), '0');
    end;
}
