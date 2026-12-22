
table 50500 "NXD Item"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; Qty; Integer) { }
        field(4; Amount; Decimal) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NXD Log";
    begin
        Log.Add('T.OnInsert ' + Code);
    end;
}

codeunit 50501 "NXD Log"
{
    SingleInstance = true;

    var
        Trace: List of [Text];
        TheDoc: Text;
        ThePort: Integer;

    procedure Reset()
    begin
        Clear(Trace);
    end;

    procedure Add(Line: Text)
    begin
        Trace.Add(Line);
    end;

    procedure Dump(): Text
    var
        Line: Text;
        Result: Text;
    begin
        foreach Line in Trace do
            Result += Line + ',';
        exit(Result);
    end;

    procedure Setup(Doc: Text; PortId: Integer)
    begin
        TheDoc := Doc;
        ThePort := PortId;
    end;

    procedure Doc(): Text
    begin
        exit(TheDoc);
    end;

    procedure PortId(): Integer
    begin
        exit(ThePort);
    end;
}

codeunit 50502 "NXD Runner"
{
    trigger OnRun()
    var
        Log: Codeunit "NXD Log";
        TB: Record "NXD Blob" temporary;
        OS: OutStream;
        InS: InStream;
    begin
        TB.Data.CreateOutStream(OS, TextEncoding::UTF8);
        OS.WriteText(Log.Doc());
        TB.Data.CreateInStream(InS);
        Xmlport.Import(Log.PortId(), InS);
    end;
}

codeunit 50503 "NXD Helper"
{
    procedure DumpRows(): Text
    var
        Item: Record "NXD Item";
        Result: Text;
    begin
        if Item.FindSet() then
            repeat
                Result += Item.Code + '=' + Item.Name + ':' + Format(Item.Qty) + ':' + Format(Item.Amount, 0, 9) + ';';
            until Item.Next() = 0;
        exit(Result);
    end;

    procedure Check(PortId: Integer; Doc: Text; Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Import(PortId, Doc);
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    // Wipes, commits one row S0, imports inside Codeunit.Run (a failed import is rolled back) and returns the outcome, the rows and the trigger trace.
    procedure Import(PortId: Integer; Doc: Text): Text
    var
        Item: Record "NXD Item";
        Log: Codeunit "NXD Log";
        Outcome: Text;
    begin
        Item.DeleteAll();
        Item.Code := 'S0';
        Item.Name := 's';
        Item.Insert();
        Commit();
        Log.Reset();
        Log.Setup(Doc, PortId);
        ClearLastError();
        if Codeunit.Run(Codeunit::"NXD Runner") then
            Outcome := 'ok'
        else
            Outcome := 'error:' + GetLastErrorText() + '|' + GetLastErrorCode();
        exit(Outcome + ' ## rows=' + DumpRows() + ' ## trace=' + Log.Dump());
    end;
}

xmlport 50530 "NXD Base3"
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
            }
        }
    }
}

xmlport 50531 "NXD P1"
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
            }
        }
    }
}

xmlport 50532 "NXD P2"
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
            }
        }
    }
}

xmlport 50533 "NXD P4"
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
            }
        }
    }
}

xmlport 50534 "NXD Lax3"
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
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50535 "NXD MzTable"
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
                MinOccurs = Zero;
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50536 "NXD MzCode"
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
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; MinOccurs = Zero; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50537 "NXD MzName"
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
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; MinOccurs = Zero; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50538 "NXD MzQty"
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
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; MinOccurs = Zero; }
            }
        }
    }
}

xmlport 50539 "NXD XmlNm"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Wrapper)
        {
            XmlName = 'Items';
            NamespacePrefix = 'p';
            tableelement(Row; "NXD Item")
            {
                XmlName = 'Item';
                NamespacePrefix = 'p';
                fieldelement(Id; Row.Code) { XmlName = 'Code'; NamespacePrefix = 'p'; }
                fieldelement(Label; Row.Name) { XmlName = 'Name'; NamespacePrefix = 'p'; }
                fieldelement(Count; Row.Qty) { XmlName = 'Qty'; NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50540 "NXD TwoA"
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
                fieldelement(Name; Item.Name) { NamespacePrefix = 'q'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50541 "NXD TwoB"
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
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'q'; }
            }
        }
    }
}

xmlport 50542 "NXD TwoC"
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
                NamespacePrefix = 'q';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'q'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'q'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'q'; }
            }
        }
    }
}

codeunit 50505 "NXD Import 1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Base3_T0_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Base3_T0_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Base3_T0_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Base3_T1_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Base3_T1_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Base3_T1_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Base3_T2_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure Base3_T2_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure Base3_T2_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure Base3_T3_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure Base3_F1_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Base3_F1_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><Code xmlns="urn:xp">R2</Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Base3_F2_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Base3_F2_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Base3_F3_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Base3_F3_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Base3_F2_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure Base3_F2_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure Base3_F2_sibC_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Base3_F2_sibC_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><Code>R2</Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Base3_F2_sibC_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><Code>R3</Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure Base3_F2_sibC_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><Code>R4</Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure Base3_F2_sibQ_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><Qty>1</Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Base3_F2_sibQ_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><Qty>2</Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Base3_F2_sibQ_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><Qty>3</Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure Base3_F2_sibQ_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><Qty>4</Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure Base3_F2_sibCQ_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name xmlns="urn:xp">n1</Name><Qty>1</Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Base3_F2_sibCQ_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><Code>R2</Code><Name xmlns="urn:xp">n2</Name><Qty>2</Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Base3_F2_sibCQ_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><Code>R3</Code><Name xmlns="urn:xp">n3</Name><Qty>3</Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure Base3_F2_sibCQ_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50530, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><Code>R4</Code><Name xmlns="urn:xp">n4</Name><Qty>4</Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure P1_T0_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50531, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P1_T0_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50531, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P1_T0_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50531, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P1_T1_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50531, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code></p:Item><Item xmlns="urn:xp"><Code>R2</Code></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P1_T1_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50531, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P1_T1_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50531, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P1_T2_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50531, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code></p:Item><p:Item><p:Code>R2</p:Code></p:Item><Item xmlns="urn:xp"><Code>R3</Code></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure P1_T2_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50531, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code></p:Item><p:Item><p:Code>R2</p:Code></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure P1_T2_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50531, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code></p:Item><p:Item><p:Code>R2</p:Code></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure P1_T3_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50531, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code></p:Item><p:Item><p:Code>R2</p:Code></p:Item><p:Item><p:Code>R3</p:Code></p:Item><Item xmlns="urn:xp"><Code>R4</Code></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure P1_F1_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50531, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:xp">R1</Code></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P1_F1_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50531, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code></p:Item><p:Item><Code xmlns="urn:xp">R2</Code></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P2_T0_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P2_T0_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P2_T0_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P2_T1_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P2_T1_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P2_T1_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P2_T2_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure P2_T2_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure P2_T2_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure P2_T3_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure P2_F1_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P2_F1_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><Code xmlns="urn:xp">R2</Code><p:Name>n2</p:Name></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P2_F2_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P2_F2_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P2_F2_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure P2_F2_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure P2_F2_sibC_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name xmlns="urn:xp">n1</Name></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P2_F2_sibC_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><Code>R2</Code><Name xmlns="urn:xp">n2</Name></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P2_F2_sibC_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50532, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name></p:Item><p:Item><Code>R3</Code><Name xmlns="urn:xp">n3</Name></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;
}

codeunit 50506 "NXD Import 2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure P4_T0_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty><Amount>1</Amount></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P4_T0_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P4_T0_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P4_T1_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty><Amount>2</Amount></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P4_T1_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2</p:Amount></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P4_T1_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P4_T2_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2</p:Amount></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty><Amount>3</Amount></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure P4_T2_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2</p:Amount></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3</p:Amount></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure P4_T2_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2</p:Amount></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure P4_T3_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2</p:Amount></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3</p:Amount></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty><Amount>4</Amount></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure P4_F1_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P4_F1_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><Code xmlns="urn:xp">R2</Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2</p:Amount></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P4_F2_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P4_F2_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty><p:Amount>2</p:Amount></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P4_F3_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty><p:Amount>1</p:Amount></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P4_F3_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty><p:Amount>2</p:Amount></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P4_F4_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><Amount xmlns="urn:xp">1</Amount></p:Item></p:Items>', 'error:The Element <Amount> is expected by Min Occurs value: Once. Element received: <Amount>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P4_F4_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><Amount xmlns="urn:xp">2</Amount></p:Item></p:Items>', 'error:The Element <Amount> is expected by Min Occurs value: Once. Element received: <Amount>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P4_F2_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2</p:Amount></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty><p:Amount>3</p:Amount></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure P4_F2_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2</p:Amount></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3</p:Amount></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty><p:Amount>4</p:Amount></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure P4_F2_sibC_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P4_F2_sibC_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><Code>R2</Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty><p:Amount>2</p:Amount></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P4_F2_sibQ_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><Qty>1</Qty><p:Amount>1</p:Amount></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P4_F2_sibQ_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><Qty>2</Qty><p:Amount>2</p:Amount></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P4_F2_sibA_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty><Amount>1</Amount></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P4_F2_sibA_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty><Amount>2</Amount></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure P4_F2_sibCQA_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name xmlns="urn:xp">n1</Name><Qty>1</Qty><Amount>1</Amount></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure P4_F2_sibCQA_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50533, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1</p:Amount></p:Item><p:Item><Code>R2</Code><Name xmlns="urn:xp">n2</Name><Qty>2</Qty><Amount>2</Amount></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;
}

codeunit 50507 "NXD Import 3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Lax3_T0_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Lax3_T0_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Lax3_T0_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Item'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure Lax3_T1_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure Lax3_T1_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item></p:Items>', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure Lax3_T1_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Lax3_T2_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure Lax3_T2_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></Item></p:Items>', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure Lax3_T2_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure Lax3_T3_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,T.OnInsert R4,');
    end;

    [Test]
    procedure Lax3_F1_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Lax3_F1_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><Code xmlns="urn:xp">R2</Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure Lax3_F2_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Lax3_F2_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure Lax3_F3_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure Lax3_F3_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item></p:Items>', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure Lax3_F2_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure Lax3_F2_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50534, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,T.OnInsert R4,');
    end;

    [Test]
    procedure MzTable_T0_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzTable_T0_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzTable_T0_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzTable_T1_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzTable_T1_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzTable_T1_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzTable_T2_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzTable_T2_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzTable_T2_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzTable_T3_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure MzTable_F1_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzTable_F1_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><Code xmlns="urn:xp">R2</Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzTable_F2_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzTable_F2_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzTable_F3_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzTable_F3_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzTable_F2_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzTable_F2_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50535, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure MzCode_T0_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzCode_T0_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzCode_T0_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzCode_T1_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzCode_T1_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzCode_T1_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzCode_T2_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzCode_T2_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzCode_T2_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzCode_T3_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure MzCode_F1_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzCode_F1_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><Code xmlns="urn:xp">R2</Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzCode_F2_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzCode_F2_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzCode_F3_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzCode_F3_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzCode_F2_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzCode_F2_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50536, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;
}

codeunit 50508 "NXD Import 4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure MzName_T0_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzName_T0_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzName_T0_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzName_T1_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzName_T1_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzName_T1_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzName_T2_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzName_T2_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzName_T2_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzName_T3_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure MzName_F1_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzName_F1_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><Code xmlns="urn:xp">R2</Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzName_F2_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzName_F2_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzName_F3_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzName_F3_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzName_F2_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzName_F2_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50537, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure MzQty_T0_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzQty_T0_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzQty_T0_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzQty_T1_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzQty_T1_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzQty_T1_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzQty_T2_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzQty_T2_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzQty_T2_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzQty_T3_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure MzQty_F1_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzQty_F1_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><Code xmlns="urn:xp">R2</Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzQty_F2_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzQty_F2_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzQty_F3_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>', 'error:The Element <Qty> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure MzQty_F3_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item></p:Items>', 'error:The Element <Qty> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure MzQty_F2_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure MzQty_F2_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50538, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure XmlNm_T0_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure XmlNm_T0_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure XmlNm_T0_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure XmlNm_T1_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure XmlNm_T1_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure XmlNm_T1_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure XmlNm_T2_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure XmlNm_T2_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure XmlNm_T2_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure XmlNm_T3_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure XmlNm_F1_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure XmlNm_F1_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><Code xmlns="urn:xp">R2</Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure XmlNm_F2_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure XmlNm_F2_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure XmlNm_F3_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure XmlNm_F3_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure XmlNm_F2_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure XmlNm_F2_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50539, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;
}

codeunit 50509 "NXD Import 5"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TwoA_T0_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoA_T0_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoA_T0_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoA_T1_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoA_T1_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoA_T1_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoA_T2_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoA_T2_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><q:Name>n3</q:Name><p:Qty>3</p:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoA_T2_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoA_T3_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><q:Name>n3</q:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure TwoA_F1_xp_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoA_F1_xp_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><Code xmlns="urn:xp">R2</Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoA_F1_xq_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xq">R1</Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoA_F1_xq_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><Code xmlns="urn:xq">R2</Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoA_F2_xp_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoA_F2_xp_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoA_F2_xp_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoA_F2_xp_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><q:Name>n3</q:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure TwoA_F2_xq_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xq">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoA_F2_xq_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xq">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoA_F2_xq_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xq">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoA_F2_xq_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><q:Name>n3</q:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xq">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure TwoA_F3_xp_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoA_F3_xp_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><q:Name>n2</q:Name><Qty xmlns="urn:xp">2</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoA_F3_xq_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><Qty xmlns="urn:xq">1</Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xq''. List of possible elements expected: ''Qty'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoA_F3_xq_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50540, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><q:Name>n2</q:Name><Qty xmlns="urn:xq">2</Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xq''. List of possible elements expected: ''Qty'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;
}

codeunit 50510 "NXD Import 6"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TwoB_T0_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoB_T0_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoB_T0_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoB_T1_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoB_T1_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoB_T1_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoB_T2_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoB_T2_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><q:Qty>3</q:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoB_T2_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></p:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoB_T3_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><q:Qty>3</q:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure TwoB_F1_xp_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoB_F1_xp_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><Code xmlns="urn:xp">R2</Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></p:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoB_F1_xq_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xq">R1</Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoB_F1_xq_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><Code xmlns="urn:xq">R2</Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoB_F2_xp_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><q:Qty>1</q:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoB_F2_xp_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><q:Qty>2</q:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoB_F2_xp_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><q:Qty>3</q:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoB_F2_xp_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><q:Qty>3</q:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><q:Qty>4</q:Qty></p:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure TwoB_F2_xq_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xq">n1</Name><q:Qty>1</q:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xq''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoB_F2_xq_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xq">n2</Name><q:Qty>2</q:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xq''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoB_F2_xq_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xq">n3</Name><q:Qty>3</q:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xq''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoB_F2_xq_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><q:Qty>3</q:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xq">n4</Name><q:Qty>4</q:Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xq''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure TwoB_F3_xp_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xp''. List of possible elements expected: ''Qty'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoB_F3_xp_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xp''. List of possible elements expected: ''Qty'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoB_F3_xq_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xq">1</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoB_F3_xq_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50541, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xq">2</Qty></p:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;
}

codeunit 50511 "NXD Import 7"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TwoC_T0_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoC_T0_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></Item></p:Items>', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoC_T0_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoC_T1_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><Item xmlns="urn:xq"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoC_T1_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><Item xmlns="urn:xq"><q:Code>R2</q:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoC_T1_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoC_T2_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><q:Code>R2</q:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></q:Item><Item xmlns="urn:xq"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoC_T2_p()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><q:Code>R2</q:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></q:Item><Item xmlns="urn:xq"><q:Code>R3</q:Code><q:Name>n3</q:Name><q:Qty>3</q:Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoC_T2_z()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><q:Code>R2</q:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></q:Item><Item xmlns="urn:z"/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoC_T3_plain()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><q:Code>R2</q:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></q:Item><q:Item><q:Code>R3</q:Code><q:Name>n3</q:Name><q:Qty>3</q:Qty></q:Item><Item xmlns="urn:xq"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure TwoC_F1_xp_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><Code xmlns="urn:xp">R1</Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xq'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoC_F1_xp_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><Code xmlns="urn:xp">R2</Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></q:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xq'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoC_F1_xq_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><Code xmlns="urn:xq">R1</Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoC_F1_xq_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><Code xmlns="urn:xq">R2</Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></q:Item></p:Items>', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoC_F2_xp_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><Name xmlns="urn:xp">n1</Name><q:Qty>1</q:Qty></q:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xq'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoC_F2_xp_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><q:Code>R2</q:Code><Name xmlns="urn:xp">n2</Name><q:Qty>2</q:Qty></q:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xq'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoC_F2_xp_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><q:Code>R2</q:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></q:Item><q:Item><q:Code>R3</q:Code><Name xmlns="urn:xp">n3</Name><q:Qty>3</q:Qty></q:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xq'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoC_F2_xp_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><q:Code>R2</q:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></q:Item><q:Item><q:Code>R3</q:Code><q:Name>n3</q:Name><q:Qty>3</q:Qty></q:Item><q:Item><q:Code>R4</q:Code><Name xmlns="urn:xp">n4</Name><q:Qty>4</q:Qty></q:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xq'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure TwoC_F2_xq_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><Name xmlns="urn:xq">n1</Name><q:Qty>1</q:Qty></q:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoC_F2_xq_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><q:Code>R2</q:Code><Name xmlns="urn:xq">n2</Name><q:Qty>2</q:Qty></q:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoC_F2_xq_r2()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><q:Code>R2</q:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></q:Item><q:Item><q:Code>R3</q:Code><Name xmlns="urn:xq">n3</Name><q:Qty>3</q:Qty></q:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,');
    end;

    [Test]
    procedure TwoC_F2_xq_r3()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><q:Code>R2</q:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></q:Item><q:Item><q:Code>R3</q:Code><q:Name>n3</q:Name><q:Qty>3</q:Qty></q:Item><q:Item><q:Code>R4</q:Code><Name xmlns="urn:xq">n4</Name><q:Qty>4</q:Qty></q:Item></p:Items>', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,T.OnInsert R2,T.OnInsert R3,');
    end;

    [Test]
    procedure TwoC_F3_xp_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><Qty xmlns="urn:xp">1</Qty></q:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xq'' has invalid child element ''Qty'' in namespace ''urn:xp''. List of possible elements expected: ''Qty'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoC_F3_xp_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><q:Code>R2</q:Code><q:Name>n2</q:Name><Qty xmlns="urn:xp">2</Qty></q:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xq'' has invalid child element ''Qty'' in namespace ''urn:xp''. List of possible elements expected: ''Qty'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoC_F3_xq_r0()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><Qty xmlns="urn:xq">1</Qty></q:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoC_F3_xq_r1()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><q:Item><q:Code>R2</q:Code><q:Name>n2</q:Name><Qty xmlns="urn:xq">2</Qty></q:Item></p:Items>', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoC_T0_plain_xp()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xp''. List of possible elements expected: ''Item'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoC_T0_p_xp()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xp''. List of possible elements expected: ''Item'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
    end;

    [Test]
    procedure TwoC_T1_plain_xp()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xp''. List of possible elements expected: ''Item'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;

    [Test]
    procedure TwoC_T1_p_xp()
    var
        H: Codeunit "NXD Helper";
    begin
        H.Check(50542, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item><Item xmlns="urn:xp"><q:Code>R2</q:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xp''. List of possible elements expected: ''Item'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=T.OnInsert R1,');
    end;
}


table 50543 "NXD Blob"
{

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}
