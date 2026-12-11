dotnet
{
    assembly("System.Xml")
    {
        type("System.Xml.XmlDocument"; NbSoXmlDocument) { }
        type("System.Xml.XmlNode"; NbSoXmlNode) { }
        type("System.Xml.XmlAttribute"; NbSoXmlAttribute) { }
        type("System.Xml.XmlAttributeCollection"; NbSoXmlAttributes) { }
        type("System.Xml.XmlElement"; NbSoXmlElement) { }
    }
}

// One test per shape next to al-runner issue 10182: a read of a property that the runtime type overrides with a setter
// only, by each lowering (property form, call form), member and variable type; the writes and reads that never needed
// the walk; an indexer.
codeunit 51820 "SO Tests"
{
    Subtype = Test;

    local procedure Cube(var Doc: DotNet NbSoXmlDocument)
    begin
        Doc := Doc.XmlDocument();
        Doc.LoadXml('<Cube currency="USD" rate="1.08"/>');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure AttrInnerText_Call_AttributeVariable()
    var
        Doc: DotNet NbSoXmlDocument;
        Attr: DotNet NbSoXmlAttribute;
    begin
        Cube(Doc);
        Attr := Doc.SelectSingleNode('/Cube/@currency');
        Check(Attr.InnerText(), 'USD');
    end;

    [Test]
    procedure AttrInnerText_Property_AttributeVariable()
    var
        Doc: DotNet NbSoXmlDocument;
        Attr: DotNet NbSoXmlAttribute;
    begin
        Cube(Doc);
        Attr := Doc.SelectSingleNode('/Cube/@currency');
        Check(Attr.InnerText, 'USD');
    end;

    [Test]
    procedure AttrInnerText_Property_NodeVariable()
    var
        Doc: DotNet NbSoXmlDocument;
        Node: DotNet NbSoXmlNode;
    begin
        Cube(Doc);
        Node := Doc.SelectSingleNode('/Cube/@currency');
        Check(Node.InnerText, 'USD');
    end;

    [Test]
    procedure AttrInnerXml_Property_NodeVariable()
    var
        Doc: DotNet NbSoXmlDocument;
        Node: DotNet NbSoXmlNode;
    begin
        Cube(Doc);
        Node := Doc.SelectSingleNode('/Cube/@currency');
        Check(Node.InnerXml, 'USD');
    end;

    [Test]
    procedure DocumentInnerText_Property_NodeVariable()
    var
        Doc: DotNet NbSoXmlDocument;
        Node: DotNet NbSoXmlNode;
    begin
        Doc := Doc.XmlDocument();
        Doc.LoadXml('<Cube><Rate>1.08</Rate></Cube>');
        Node := Doc;
        Check(Node.InnerText, '1.08');
    end;

    [Test]
    procedure DocumentInnerText_Call_DocumentVariable()
    var
        Doc: DotNet NbSoXmlDocument;
    begin
        Doc := Doc.XmlDocument();
        Doc.LoadXml('<Cube><Rate>1.08</Rate></Cube>');
        Check(Doc.InnerText(), '1.08');
    end;

    [Test]
    procedure AttrValue_Property_Control()
    var
        Doc: DotNet NbSoXmlDocument;
        Attr: DotNet NbSoXmlAttribute;
    begin
        Cube(Doc);
        Attr := Doc.SelectSingleNode('/Cube/@currency');
        Check(Attr.Value, 'USD');
    end;

    [Test]
    procedure ElementInnerText_Property_Control()
    var
        Doc: DotNet NbSoXmlDocument;
        Node: DotNet NbSoXmlNode;
    begin
        Doc := Doc.XmlDocument();
        Doc.LoadXml('<Cube><Rate>1.08</Rate></Cube>');
        Node := Doc.SelectSingleNode('/Cube/Rate');
        Check(Node.InnerText, '1.08');
    end;

    [Test]
    procedure AttrInnerText_Assign_ThenRead()
    var
        Doc: DotNet NbSoXmlDocument;
        Attr: DotNet NbSoXmlAttribute;
    begin
        Cube(Doc);
        Attr := Doc.SelectSingleNode('/Cube/@currency');
        Attr.InnerText := 'EUR';
        Check(Attr.Value, 'EUR');
    end;

    [Test]
    procedure AttrInnerText_AssignAsCall_ThenRead()
    var
        Doc: DotNet NbSoXmlDocument;
        Attr: DotNet NbSoXmlAttribute;
    begin
        Cube(Doc);
        Attr := Doc.SelectSingleNode('/Cube/@currency');
        Attr.InnerText('GBP');
        Check(Attr.Value, 'GBP');
    end;

    [Test]
    procedure Indexer_ItemOf_Control()
    var
        Doc: DotNet NbSoXmlDocument;
        Elem: DotNet NbSoXmlElement;
        Attrs: DotNet NbSoXmlAttributes;
        Attr: DotNet NbSoXmlAttribute;
    begin
        Cube(Doc);
        Elem := Doc.DocumentElement();
        Attrs := Elem.Attributes();
        Attr := Attrs.ItemOf('rate');
        Check(Attr.Value, '1.08');
    end;
}
