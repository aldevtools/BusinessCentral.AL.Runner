table 50480 "NXR Item"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50481 "NXR Blob"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

xmlport 50482 "NXR One Prefix"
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
            tableelement(Item; "NXR Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50483 "NXR Two Prefixes"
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
            tableelement(Item; "NXR Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50484 "NXR Fields Only"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {

            tableelement(Item; "NXR Item")
            {

                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50485 "NXR Fields Only Triggers"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {

            tableelement(Item; "NXR Item")
            {

                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }

                trigger OnBeforeInsertRecord()
                begin
                end;

                trigger OnAfterInsertRecord()
                begin
                end;
            }
        }
    }
}

codeunit 50486 "NXR Helper"
{
    procedure Check(PortId: Integer; Doc: Text; Expected: Text)
    var
        Item: Record "NXR Item";
        B: Record "NXR Blob" temporary;
        OS: OutStream;
        InS: InStream;
        Rows: Text;
        Actual: Text;
    begin
        Item.DeleteAll();
        B.Data.CreateOutStream(OS, TextEncoding::UTF8);
        OS.WriteText(Doc);
        B.Data.CreateInStream(InS);
        ClearLastError();
        asserterror begin
            Xmlport.Import(PortId, InS);
            if Item.FindSet() then
                repeat
                    Rows += Item.Code + '=' + Item.Name + ';';
                until Item.Next() = 0;
            Error('imported');
        end;
        if GetLastErrorText() = 'imported' then
            Actual := 'ok:' + Rows
        else
            Actual := 'error:' + GetLastErrorText() + '|' + GetLastErrorCode();
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;
}

codeunit 50487 "NXR Tests"
{
    Subtype = Test;

    [Test]
    procedure P1_RowSecondAttr()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50482, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp" a="1"><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;

    [Test]
    procedure P1_RowXmlnsQ()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50482, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp" xmlns:q="urn:xq"><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;

    [Test]
    procedure P1_FieldAttr()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50482, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:xp" x="1">R1</Code><p:Name>n1</p:Name></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;

    [Test]
    procedure P2_RowSecondAttr()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50483, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp" a="1"><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></p:Items>', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml');
    end;

    [Test]
    procedure P2_RowXmlnsQ()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50483, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp" xmlns:q="urn:xq"><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;

    [Test]
    procedure P2_FieldAttr()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50483, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:xp" x="1">R1</Code><p:Name>n1</p:Name></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;

    [Test]
    procedure FO_RowSecondAttr()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50484, '<Items xmlns:p="urn:xp"><Item xmlns="urn:xp" a="1"><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' has invalid child element ''Item'' in namespace ''urn:xp''. List of possible elements expected: ''Item''.|XmlPortInvalidXml');
    end;

    [Test]
    procedure FO_FieldAttr()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50484, '<Items xmlns:p="urn:xp"><Item><Code xmlns="urn:xp" x="1">R1</Code><p:Name>n1</p:Name></Item></Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml');
    end;

    [Test]
    procedure FO_FieldDefaultNs()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50484, '<Items xmlns:p="urn:xp"><Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name></Item></Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml');
    end;

    [Test]
    procedure FO_RowDefaultNs()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50484, '<Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' has invalid child element ''Item'' in namespace ''urn:xp''. List of possible elements expected: ''Item''.|XmlPortInvalidXml');
    end;

    [Test]
    procedure FT_RowSecondAttr()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50485, '<Items xmlns:p="urn:xp"><Item xmlns="urn:xp" a="1"><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' has invalid child element ''Item'' in namespace ''urn:xp''. List of possible elements expected: ''Item''.|XmlPortInvalidXml');
    end;

    [Test]
    procedure FT_FieldAttr()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50485, '<Items xmlns:p="urn:xp"><Item><Code xmlns="urn:xp" x="1">R1</Code><p:Name>n1</p:Name></Item></Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml');
    end;

    [Test]
    procedure FT_FieldDefaultNs()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50485, '<Items xmlns:p="urn:xp"><Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name></Item></Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata');
    end;

    [Test]
    procedure FT_RowDefaultNs()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50485, '<Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' has invalid child element ''Item'' in namespace ''urn:xp''. List of possible elements expected: ''Item''.|XmlPortInvalidXml');
    end;

}

// Main and head both refuse these (a prefix the port does not declare): a refused test leaves state the next one reads, so they run last.
codeunit 50488 "NXR Tests Refused"
{
    Subtype = Test;

    [Test]
    procedure FO_RowXmlnsQ()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50484, '<Items xmlns:p="urn:xp"><Item xmlns="urn:xp" xmlns:q="urn:xq"><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></Items>', 'refused on main and head: a prefix the port does not declare');
    end;

    [Test]
    procedure FO_RowOtherPrefix()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50484, '<Items xmlns:p="urn:xp"><Item xmlns:r="urn:xp"><r:Code>R1</r:Code><r:Name>n1</r:Name></Item></Items>', 'ok:R1=n1;');
    end;

    [Test]
    procedure FT_RowXmlnsQ()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50485, '<Items xmlns:p="urn:xp"><Item xmlns="urn:xp" xmlns:q="urn:xq"><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></Items>', 'refused on main and head: a prefix the port does not declare');
    end;

    [Test]
    procedure FT_RowOtherPrefix()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50485, '<Items xmlns:p="urn:xp"><Item xmlns:r="urn:xp"><r:Code>R1</r:Code><r:Name>n1</r:Name></Item></Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <r:Code>.|XmlPortMetadata');
    end;

}
