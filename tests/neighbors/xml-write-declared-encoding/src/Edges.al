// Shapes at the edge of corpus PR 2447. Not measured there, so main's answer stays: `Refused_*` are not run on main and here.
codeunit 79603 "WDE Edges"
{
    Subtype = Test;

    var
        Blob: Codeunit "Temp Blob";
        Cell: Codeunit "WDE Cell";

    // The document `write_to_position` serves (XmlDeclaration.Create with iso-8859-1), with a character ISO-8859-1 has no byte for:
    // the declaration as in `X windows-1252 lower`, the reference of `P iso-8859-1 non-ascii`.
    [Test]
    procedure BuiltLatin1_Reference()
    var
        Doc: XmlDocument;
        Root: XmlElement;
        OutS: OutStream;
        Txt: Text;
    begin
        Doc := XmlDocument.Create();
        Doc.SetDeclaration(XmlDeclaration.Create('1.0', 'iso-8859-1', ''));
        Root := XmlElement.Create('r');
        Root.Add(XmlText.Create(Cell.NonAscii()));
        Doc.Add(Root);
        Clear(Blob);
        Blob.CreateOutStream(OutS);
        Doc.WriteTo(OutS);
        Doc.WriteTo(Txt);
        Cell.Same('text', '<?xml version="1.0" encoding="iso-8859-1" standalone=""?>\r\n<r><U+00E4>&#x20AC;</r>', Cell.Show(Txt));
        Cell.Same('len', '75', Format(Blob.Length()));
    end;

    // An OutStream opened after the WriteTo writes from the start, as over any other content.
    [Test]
    procedure NewOutStreamAfter()
    var
        OutS: OutStream;
    begin
        WriteXml('<?xml version="1.0" encoding="iso-8859-1"?><r/>', OutS);
        Clear(OutS);
        Blob.CreateOutStream(OutS);
        OutS.WriteText('abc');
        Cell.Same('len', '50', Format(Blob.Length()));
    end;

    [Test]
    procedure SameOutStreamAfter()
    var
        OutS: OutStream;
    begin
        WriteXml('<?xml version="1.0" encoding="iso-8859-1"?><r/>', OutS);
        OutS.WriteText('abc');
    end;

    // Through an XmlNode the Text keeps the character; so it does when the encoding has no byte for one in an attribute value.
    [Test]
    procedure TextKeepsTheCharacter()
    var
        Doc: XmlDocument;
        Txt: Text;
    begin
        XmlDocument.ReadFrom('<?xml version="1.0" encoding="iso-8859-1"?><r>' + Cell.NonAscii() + '</r>', Doc);
        Doc.AsXmlNode().WriteTo(Txt);
        Cell.Same('node', '<?xml version="1.0" encoding="iso-8859-1"?>\r\n<r><U+00E4><U+20AC></r>', Cell.Show(Txt));
        XmlDocument.ReadFrom('<?xml version="1.0" encoding="iso-8859-1"?><r a="' + Cell.NonAscii() + '">' + Cell.NonAscii() + '</r>', Doc);
        Doc.WriteTo(Txt);
        Cell.Same('attribute', '<?xml version="1.0" encoding="iso-8859-1"?>\r\n<r a="<U+00E4><U+20AC>"><U+00E4><U+20AC></r>', Cell.Show(Txt));
    end;

    [Test]
    procedure Refused_AttributeCharacter()
    var
        OutS: OutStream;
    begin
        WriteXml('<?xml version="1.0" encoding="iso-8859-1"?><r a="' + Cell.NonAscii() + '"/>', OutS);
    end;

    [Test]
    procedure Refused_Windows1252Character()
    var
        Character: Text;
        OutS: OutStream;
    begin
        Character := 'a';
        Character[1] := 256;
        WriteXml('<?xml version="1.0" encoding="windows-1252"?><r>' + Character + '</r>', OutS);
    end;

    [Test]
    procedure Refused_OtherName()
    var
        OutS: OutStream;
    begin
        WriteXml('<?xml version="1.0" encoding="windows-1250"?><r/>', OutS);
    end;

    [Test]
    procedure Refused_Standalone()
    var
        OutS: OutStream;
    begin
        WriteXml('<?xml version="1.0" encoding="iso-8859-1" standalone="yes"?><r/>', OutS);
    end;

    [Test]
    procedure Refused_CommentBesideRoot()
    var
        OutS: OutStream;
    begin
        WriteXml('<?xml version="1.0" encoding="iso-8859-1"?><!--c--><r/>', OutS);
    end;

    [Test]
    procedure Refused_BlobHoldsBytes()
    var
        Doc: XmlDocument;
        OutS: OutStream;
    begin
        XmlDocument.ReadFrom('<?xml version="1.0" encoding="iso-8859-1"?><r/>', Doc);
        Clear(Blob);
        Blob.CreateOutStream(OutS);
        OutS.WriteText('abc');
        Doc.WriteTo(OutS);
    end;

    [Test]
    procedure Refused_XmlNode()
    var
        Doc: XmlDocument;
        OutS: OutStream;
    begin
        XmlDocument.ReadFrom('<?xml version="1.0" encoding="iso-8859-1"?><r/>', Doc);
        Clear(Blob);
        Blob.CreateOutStream(OutS);
        Doc.AsXmlNode().WriteTo(OutS);
    end;

    [Test]
    procedure Refused_Options()
    var
        Doc: XmlDocument;
        Options: XmlWriteOptions;
        OutS: OutStream;
    begin
        XmlDocument.ReadFrom('<?xml version="1.0" encoding="iso-8859-1"?><r/>', Doc);
        Options.PreserveWhitespace(true);
        Clear(Blob);
        Blob.CreateOutStream(OutS);
        Doc.WriteTo(Options, OutS);
    end;

    local procedure WriteXml(Xml: Text; var OutS: OutStream)
    var
        Doc: XmlDocument;
    begin
        XmlDocument.ReadFrom(Xml, Doc);
        Clear(Blob);
        Blob.CreateOutStream(OutS);
        Doc.WriteTo(OutS);
    end;
}
