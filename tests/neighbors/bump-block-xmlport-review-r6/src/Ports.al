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
    procedure FO_RootDefaultNs()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50484, '<Items xmlns="urn:xp"><Item><p:Code xmlns:p="urn:xp">R1</p:Code><p:Name xmlns:p="urn:xp">n1</p:Name></Item></Items>', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Items'' element is not declared.|XmlPortInvalidXml');
    end;

    [Test]
    procedure FO_RootPrefixed()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50484, '<p:Items xmlns:p="urn:xp"><Item><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></p:Items>', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Items'' element is not declared.|XmlPortInvalidXml');
    end;

    [Test]
    procedure FO_RootOtherUri()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50484, '<Items xmlns="urn:other"><Item><p:Code xmlns:p="urn:xp">R1</p:Code><p:Name xmlns:p="urn:xp">n1</p:Name></Item></Items>', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound');
    end;

    [Test]
    procedure FO_RowUnmeasuredDecl()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50484, '<Items xmlns:p="urn:xp"><Item xmlns:q="urn:z"><p:Bad/></Item></Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Bad'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml');
    end;

    [Test]
    procedure FT_RootDefaultNs()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50485, '<Items xmlns="urn:xp"><Item><p:Code xmlns:p="urn:xp">R1</p:Code><p:Name xmlns:p="urn:xp">n1</p:Name></Item></Items>', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound');
    end;

    [Test]
    procedure FT_RootPrefixed()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50485, '<p:Items xmlns:p="urn:xp"><Item><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></p:Items>', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound');
    end;

    [Test]
    procedure FT_RootOtherUri()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50485, '<Items xmlns="urn:other"><Item><p:Code xmlns:p="urn:xp">R1</p:Code><p:Name xmlns:p="urn:xp">n1</p:Name></Item></Items>', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound');
    end;

    [Test]
    procedure FT_RowUnmeasuredDecl()
    var
        Helper: Codeunit "NXR Helper";
    begin
        Helper.Check(50485, '<Items xmlns:p="urn:xp"><Item xmlns:q="urn:z"><p:Bad/></Item></Items>', 'refused on main and head: a document with namespaces the port does not declare');
    end;
}
