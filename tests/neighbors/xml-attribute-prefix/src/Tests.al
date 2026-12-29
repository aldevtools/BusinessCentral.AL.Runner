codeunit 50321 "NB Xml Made Up Prefix"
{
    Subtype = Test;

    [Test]
    procedure CollectionSetOnNamespacedElement()
    var
        E: XmlElement;
        C: XmlAttributeCollection;
    begin
        E := XmlElement.Create('e', 'urn:a');
        C := E.Attributes();
        C.Set('k', 'urn:b', 'v');
        Show(E);
    end;

    [Test]
    procedure SetAgainOnCreateMadeAttribute()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('k', 'urn:b', 'v'));
        E.SetAttribute('k', 'urn:b', 'w');
        Show(E);
    end;

    [Test]
    procedure NumberAfterReusedAncestorPrefix()
    var
        P: XmlElement;
        E: XmlElement;
    begin
        Root('<p xmlns:q="urn:x" />', P);
        E := XmlElement.Create('e', 'urn:a');
        E.SetAttribute('k', 'urn:x', 'v');
        E.SetAttribute('j', 'urn:b', 'w');
        P.Add(E);
        Show(P);
    end;

    [Test]
    procedure NumberDeclaredByTheElement()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('e', 'urn:a');
        E.Add(XmlAttribute.CreateNamespaceDeclaration('p2', 'urn:x'));
        E.Add(XmlAttribute.CreateNamespaceDeclaration('p3', 'urn:y'));
        E.SetAttribute('k', 'urn:b', 'v');
        Show(E);
    end;

    [Test]
    procedure AloneChildNamespaceDeclaredFurtherUp()
    var
        P: XmlElement;
        M: XmlElement;
        E: XmlElement;
    begin
        Root('<p xmlns:q="urn:b" />', P);
        M := XmlElement.Create('m');
        E := XmlElement.Create('e', 'urn:a');
        E.SetAttribute('k', 'urn:b', 'v');
        M.Add(E);
        P.Add(M);
        Show(M);
    end;

    [Test]
    procedure PrefixReadWithTwoAncestorDeclarations()
    var
        P: XmlElement;
        E: XmlElement;
        A: XmlAttribute;
    begin
        Root('<p xmlns:q="urn:b" xmlns:r="urn:b" />', P);
        E := XmlElement.Create('e');
        E.SetAttribute('k', 'urn:b', 'v');
        P.Add(E);
        E.Attributes().Get('k', 'urn:b', A);
        Error('[%1|%2]', A.NamespacePrefix(), A.Name());
    end;

    [Test]
    procedure FormatOfElement()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('e', 'urn:a');
        E.SetAttribute('k', 'urn:b', 'v');
        Error('%1', Format(E));
    end;

    [Test]
    procedure AttributeInTheXmlNamespace()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('e', 'urn:a');
        E.SetAttribute('space', 'http://www.w3.org/XML/1998/namespace', 'preserve');
        Show(E);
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
