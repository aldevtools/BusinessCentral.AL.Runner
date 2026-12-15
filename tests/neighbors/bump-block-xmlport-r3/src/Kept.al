xmlport 50560 "NXD K TwoLax"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp', q = 'urn:xq';
    UseRequestPage = false;
    UseLax = true;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXD Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'q'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}
xmlport 50561 "NXD K TwoMz"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp', q = 'urn:xq';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXD Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'q'; MinOccurs = Zero; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}
xmlport 50562 "NXD K Five"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXD Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                fieldelement(Amount; Item.Amount) { NamespacePrefix = 'p'; }
                fieldelement(Code2; Item.Code) { NamespacePrefix = 'p'; }
            }
        }
    }
}
xmlport 50563 "NXD K LaxMz"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;
    UseLax = true;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXD Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; MinOccurs = Zero; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}
xmlport 50564 "NXD K OtherUri"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:a';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXD Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50571 "NXD K Trig"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXD Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }

                trigger OnAfterInitRecord()
                begin
                end;
            }
        }
    }
}
codeunit 50565 "NXD Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Table_ExtraAttribute_Served()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp" a="1"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Table_TextBeside()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp">x<Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Table_ElementBelowField()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code><b/></Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Field_ExtraAttribute()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp" a="1">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Field_TextBeside()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item>x<p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Field_OnePair_Xq_Served()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xq">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xq''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Table_OnePair_Xq_Served()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Table_OnePair_OtherForeign_Served()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:y"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:y''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Table_NodeTrigger_FirstRow()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50571, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Table_NodeTrigger_SecondRow()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50571, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Table_BelowField()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code xmlns="urn:xp"><x/></p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;
}
