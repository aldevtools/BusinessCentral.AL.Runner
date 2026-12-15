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

codeunit 50565 "NXD Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure WrongRoot_InheritedDefaultNs()
    var
        H: Codeunit "NXD Helper";
    begin
        // The root is not the port's: the children that inherit the default namespace keep main's answer (review round 4, HIGH 1).
        H.Check(50530, '<p:Other xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Other>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Table_RowAfter()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Field_RowAfter()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Lax_Table_RowAfter()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Table_ExtraAttribute()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp" a="1"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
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
    procedure Field_RowDeclaresPrefix()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item xmlns:z="urn:z"><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Field_TextBeside()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item>x<p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Field_OtherUri_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:z">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Field_OnePair_Xq()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xq">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Table_OnePair_Xq()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Table_OnePair_OtherForeign()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:y"/></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Table_OnePair_ZWithContent()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:z"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Field1_PlainSecond()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:xp">R1</Code><Name>n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Field3_PlainFirst()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><Code>R1</Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Field2_WrongPrefixSibling()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><Name xmlns="urn:xq">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Lax_Field2_PlainSibling()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Lax_Field_Z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:z">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoA_Table_Xq()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoC_Table_Z_WithContent()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:z"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoLax_Table()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50560, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoLax_Field()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50560, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xq">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoMz_Table()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50561, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoMz_Field()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50561, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xq">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Five_Table()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50562, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty><Amount>1</Amount><Code2>R1</Code2></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Five_Field()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50562, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount><p:Code2>R1</p:Code2></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure LaxMz_Table()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50563, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure LaxMz_Field()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50563, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure OtherUri_Table()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50564, '<p:Items xmlns:p="urn:a"><Item xmlns="urn:a"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure OtherUri_Field()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50564, '<p:Items xmlns:p="urn:a"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:a">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
    end;
}
