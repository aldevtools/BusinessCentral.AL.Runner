// Shapes next to the measured ones. None of them has a cell of its own.
xmlport 69290 "NB31 Table Import"
{
    Format = Xml;
    Direction = Import;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';

    schema
    {
        textelement(Root)
        {
            tableelement(Buf; Integer)
            {
                NamespacePrefix = '';
                XmlName = 'Row';
                UseTemporary = true;
                AutoSave = false;
                textelement(Val) { }
            }
            textelement(Other) { NamespacePrefix = 'ns1'; MinOccurs = Zero; }
        }
    }
}

xmlport 69291 "NB31 Default Attribute"
{
    Format = Xml;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d';
    UseDefaultNamespace = false;

    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            tableelement(Row; Integer)
            {
                SourceTableView = where(Number = const(1));
                fieldattribute(Att; Row.Number) { NamespacePrefix = ''; }
            }
        }
    }
}

xmlport 69292 "NB31 Both Text"
{
    Format = Xml;
    Direction = Both;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';

    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(Child)
            {
                NamespacePrefix = '';
                trigger OnBeforePassVariable()
                begin
                    Child := 'c';
                end;
            }
        }
    }
}

xmlport 69293 "NB31 Utf16"
{
    Format = Xml;
    Direction = Export;
    Encoding = UTF16;
    UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';

    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(Child) { NamespacePrefix = ''; }
        }
    }
}

// A "" entry and a prefixed root, no node with NamespacePrefix = '' (the shape of xmlport 69237, a text element only).
xmlport 69294 "NB31 Entry No Blank"
{
    Format = Xml;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';

    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(Child)
            {
                trigger OnBeforePassVariable()
                begin
                    Child := 'c';
                end;
            }
        }
    }
}

codeunit 69260 "NB31 Tests"
{
    Subtype = Test;

    [Test]
    procedure Elements()
    begin
        Check(Xmlport::"LT XN0 Elements", '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<ns1:Root xmlns:ns1="urn:lt-xn">|  <Blank>blank</Blank>|  <Omitted>omitted</Omitted>|  <ns1:Prefixed>prefixed</ns1:Prefixed>|  <Grp>|    <InnerOmitted>inneromitted</InnerOmitted>|    <ns1:InnerPrefixed>innerprefixed</ns1:InnerPrefixed>|    <InnerBlank>innerblank</InnerBlank>|  </Grp>|</ns1:Root>|');
    end;

    [Test]
    procedure TableAndFields()
    begin
        Check(Xmlport::"LT XN0 Table", '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<ns1:Root xmlns:ns1="urn:lt-xn">|  <RowBlank TextAttBlank="textattblank" TextAttPrefixed="textattprefixed" FldAttBlank="1" FldAttOmitted="1" FldAttPrefixed="1">|    <FldBlank>1</FldBlank>|    <FldOmitted>1</FldOmitted>|    <ns1:FldPrefixed>1</ns1:FldPrefixed>|    <ns1:TextPrefixed>textprefixed</ns1:TextPrefixed>|  </RowBlank>|  <RowOmitted>|    <FldBlank2>2</FldBlank2>|    <FldOmitted2>2</FldOmitted2>|  </RowOmitted>|  <After>after</After>|</ns1:Root>|');
    end;

    [Test]
    procedure BlankRootText()
    begin
        Check(Xmlport::"LT XN0 Root Text", '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root xmlns:ns1="urn:lt-xn">|  <ns1:Prefixed>prefixed</ns1:Prefixed>|  <Omitted>omitted</Omitted>|  <Blank>blank</Blank>|</Root>|');
    end;

    [Test]
    procedure BlankRootTable()
    begin
        Check(Xmlport::"LT XN0 Root Table", '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root xmlns:ns1="urn:lt-xn">|  <ns1:FldPrefixed>1</ns1:FldPrefixed>|  <FldOmitted>1</FldOmitted>|  <FldBlank>1</FldBlank>|</Root>|');
    end;

    [Test]
    procedure DefaultUnused()
    begin
        Check(Xmlport::"LT XN0 Def Unused", '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<ns1:Root xmlns:ns1="urn:lt-xn">|  <Blank>blank</Blank>|  <Omitted>omitted</Omitted>|  <ns1:Prefixed>prefixed</ns1:Prefixed>|  <RowBlank>|    <FldBlank>1</FldBlank>|    <FldOmitted>1</FldOmitted>|  </RowBlank>|</ns1:Root>|');
    end;

    [Test]
    procedure DefaultUsed()
    begin
        Check(Xmlport::"LT XN0 Def Used", '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root xmlns:ns1="urn:lt-xn" xmlns="urn:lt-xn">|  <Blank xmlns="urn:lt-xn-d">blank</Blank>|  <Omitted xmlns="urn:lt-xn-d">omitted</Omitted>|  <ns1:Prefixed>prefixed</ns1:Prefixed>|  <RowBlank xmlns="urn:lt-xn-d">|    <FldBlank>1</FldBlank>|    <FldOmitted>1</FldOmitted>|  </RowBlank>|</Root>|');
    end;

    [Test]
    procedure DefaultGenerated()
    begin
        Check(Xmlport::"LT XN0 Def Generated", '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root xmlns:ns1="urn:lt-xn" xmlns="urn:lt-xn">|  <Blank xmlns="urn:microsoft-dynamics-nav/xmlports/x69206">blank</Blank>|  <Omitted xmlns="urn:microsoft-dynamics-nav/xmlports/x69206">omitted</Omitted>|  <ns1:Prefixed>prefixed</ns1:Prefixed>|  <RowBlank xmlns="urn:microsoft-dynamics-nav/xmlports/x69206">|    <FldBlank>1</FldBlank>|    <FldOmitted>1</FldOmitted>|  </RowBlank>|</Root>|');
    end;

    [Test]
    procedure EmptyEntry()
    begin
        Check(Xmlport::"LT XN0 Empty Entry", '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root xmlns:ns1="urn:lt-xn" xmlns="urn:lt-xn">|  <Blank>blank</Blank>|  <Omitted>omitted</Omitted>|  <ns1:Prefixed>prefixed</ns1:Prefixed>|  <RowBlank>|    <FldBlank>1</FldBlank>|    <FldOmitted>1</FldOmitted>|  </RowBlank>|</Root>|');
    end;

    [Test]
    procedure DefaultBlankRoot()
    begin
        Check(Xmlport::"LT XN0 Def Root Blank", '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root xmlns:ns1="urn:lt-xn" xmlns="urn:lt-xn-d">|  <Blank>blank</Blank>|  <Omitted>omitted</Omitted>|  <ns1:Prefixed>prefixed</ns1:Prefixed>|  <RowBlank>|    <FldBlank>1</FldBlank>|    <FldOmitted>1</FldOmitted>|  </RowBlank>|</Root>|');
    end;

    [Test]
    procedure EmptyEntryBlankRoot()
    begin
        Check(Xmlport::"LT XN0 Entry Root Blank", '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root xmlns:ns1="urn:lt-xn" xmlns="urn:lt-xn-e">|  <Blank>blank</Blank>|  <Omitted>omitted</Omitted>|  <ns1:Prefixed>prefixed</ns1:Prefixed>|  <RowBlank>|    <FldBlank>1</FldBlank>|    <FldOmitted>1</FldOmitted>|  </RowBlank>|</Root>|');
    end;

    [Test]
    procedure ImportBlankChildBelowPrefixedRoot()
    begin
        Import(Xmlport::"LT XN0 Imp Blank", '<ns1:Root xmlns:ns1="urn:lt-xn"><Child>x</Child></ns1:Root>', 'XmlPortNodeProcess');
    end;

    [Test]
    procedure ImportBlankRootAndChild()
    begin
        Import(Xmlport::"LT XN0 Imp Root Blank", '<Root><Child>x</Child></Root>', 'got x');
    end;

    [Test]
    procedure ImportBlankTableBelowPrefixedRoot()
    begin
        Import(Xmlport::"LT XN0 Imp Table Blank", '<ns1:Root xmlns:ns1="urn:lt-xn"><Row><Val>x</Val></Row></ns1:Root>', 'XmlPortNodeProcess');
    end;

    [Test]
    procedure NeighborTableImport()
    begin
        Import(Xmlport::"NB31 Table Import", '<Root><Row><Val>x</Val></Row></Root>', '');
    end;

    [Test]
    procedure NeighborDefaultAttribute()
    begin
        Check(Xmlport::"NB31 Default Attribute", '');
    end;

    [Test]
    procedure NeighborBothText()
    begin
        Check(Xmlport::"NB31 Both Text", '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<ns1:Root xmlns:ns1="urn:lt-xn">|  <Child>c</Child>|</ns1:Root>|');
    end;

    [Test]
    procedure NeighborUtf16()
    begin
        Check(Xmlport::"NB31 Utf16", '');
    end;

    [Test]
    procedure NeighborEmptyEntryWithoutBlankNode()
    begin
        Check(Xmlport::"NB31 Entry No Blank", '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root xmlns:ns1="urn:lt-xn" xmlns="urn:lt-xn">|  <Child>c</Child>|</Root>|');
    end;

    local procedure Check(Id: Integer; Expected: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
        Line: Text;
        Actual: Text;
    begin
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Xmlport.Export(Id, OutS);
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            Actual += Line + '|';
        end;
        if (Expected <> '') and (Actual <> Expected) then
            Error('got %1', Actual);
    end;

    [TryFunction]
    local procedure TryImport(Id: Integer; Document: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
    begin
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Document);
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(Id, InS);
    end;

    local procedure Import(Id: Integer; Document: Text; Expected: Text)
    var
        Actual: Text;
    begin
        if not TryImport(Id, Document) then begin
            Actual := GetLastErrorText();
            if not Actual.StartsWith('got ') then
                Actual := GetLastErrorCode();
        end;
        if Actual <> Expected then
            Error('outcome %1', Actual);
    end;
}
