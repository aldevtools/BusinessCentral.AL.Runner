// Shapes head newly serves. They run before the codeunit with the refusals, so no refused test flags them.
codeunit 50319 "NB Xml Prefix Served"
{
    Subtype = Test;

    [Test]
    procedure InnerXmlDirectChild()
    var
        P: XmlElement;
        E: XmlElement;
    begin
        P := XmlElement.Create('p');
        E := XmlElement.Create('e', 'urn:a');
        E.SetAttribute('k', 'urn:b', 'v');
        P.Add(E);
        Error('%1', P.InnerXml());
    end;

    [Test]
    procedure InnerXmlNestedElement()
    var
        P: XmlElement;
        M: XmlElement;
        E: XmlElement;
    begin
        P := XmlElement.Create('p');
        M := XmlElement.Create('m');
        E := XmlElement.Create('e', 'urn:a');
        E.SetAttribute('k', 'urn:b', 'v');
        M.Add(E);
        P.Add(M);
        Error('%1', P.InnerXml());
    end;

    [Test]
    procedure WriteToOfSelectedNode()
    var
        P: XmlElement;
        E: XmlElement;
        N: XmlNode;
        T: Text;
    begin
        P := XmlElement.Create('p');
        E := XmlElement.Create('e', 'urn:a');
        E.SetAttribute('k', 'urn:b', 'v');
        P.Add(E);
        P.SelectSingleNode('*', N);
        N.WriteTo(T);
        Error('%1', T);
    end;

    [Test]
    procedure WriteToWithWriteOptions()
    var
        E: XmlElement;
        Options: XmlWriteOptions;
        T: Text;
    begin
        E := XmlElement.Create('e', 'urn:a');
        E.SetAttribute('k', 'urn:b', 'v');
        Options.PreserveWhitespace(true);
        E.WriteTo(Options, T);
        Error('%1', T);
    end;
}
