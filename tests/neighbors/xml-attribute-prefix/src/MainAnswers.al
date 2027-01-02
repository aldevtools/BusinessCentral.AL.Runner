// Shapes main answers. A codeunit of its own with the lower id, so no refused test before them flags them.
codeunit 50320 "NB Xml Prefix Main Answers"
{
    Subtype = Test;

    [Test]
    procedure CreateAndAddOnPlainElement()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('k', 'urn:b', 'v'));
        Show(E);
    end;

    [Test]
    procedure AloneOneDeclaredOneNotOnAncestor()
    var
        P: XmlElement;
        E: XmlElement;
    begin
        Root('<p xmlns:q="urn:b" />', P);
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('k', 'urn:b', 'v'));
        E.Add(XmlAttribute.Create('j', 'urn:c', 'w'));
        P.Add(E);
        Show(E);
    end;

    [Test]
    procedure TwoAncestorPrefixesForOneNamespace()
    var
        P: XmlElement;
        E: XmlElement;
    begin
        Root('<p xmlns:q="urn:b" xmlns:r="urn:b" />', P);
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('k', 'urn:b', 'v'));
        P.Add(E);
        Show(P);
    end;

    [Test]
    procedure InnerXmlCreateAndAddDirectChild()
    var
        P: XmlElement;
        E: XmlElement;
    begin
        P := XmlElement.Create('p', 'urn:a');
        E := XmlElement.Create('e', 'urn:a');
        E.Add(XmlAttribute.Create('k', 'urn:b', 'v'));
        P.Add(E);
        Error('%1', P.InnerXml());
    end;

    [Test]
    procedure InnerXmlTwoAncestorDeclarations()
    var
        P: XmlElement;
        E: XmlElement;
    begin
        Root('<p xmlns:q="urn:b" xmlns:r="urn:b" />', P);
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('k', 'urn:b', 'v'));
        P.Add(E);
        Error('%1', P.InnerXml());
    end;

    local procedure Root(Xml: Text; var P: XmlElement)
    var
        Doc: XmlDocument;
    begin
        XmlDocument.ReadFrom(Xml, Doc);
        Doc.GetRoot(P);
    end;

    local procedure Show(E: XmlElement)
    var
        T: Text;
    begin
        E.WriteTo(T);
        Error('%1', T);
    end;
}
