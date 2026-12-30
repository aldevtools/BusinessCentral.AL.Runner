// Ports that no BC cell has: main's answer, or a refusal where main writes an element name without a prefix before its colon.
xmlport 69390 "NB31 V Attribute Names"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) { NamespacePrefix = ''; textattribute(A) { NamespacePrefix = 'ns1'; trigger OnBeforePassVariable() begin A := 'a'; end; } } } }
}
xmlport 69391 "NB31 V Shared Table"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; tableelement(Row; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(1)); fieldelement(F; Row.Number) { NamespacePrefix = 'ns2'; } } } }
}
xmlport 69392 "NB31 V Shared Named Root"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) { NamespacePrefix = ''; } } }
}
xmlport 69393 "NB31 V Used Attribute"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) { NamespacePrefix = 'ns1'; textattribute(A) { NamespacePrefix = ''; trigger OnBeforePassVariable() begin A := 'a'; end; } } } }
}
xmlport 69394 "NB31 V Both Blank Root"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = ''; textelement(C) { NamespacePrefix = 'ns1'; } } }
}
xmlport 69395 "NB31 V Named Table Root"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema { tableelement(Root; Integer) { NamespacePrefix = 'ns1'; SourceTableView = where(Number = const(1)); fieldelement(F; Root.Number) { NamespacePrefix = ''; } } }
}

codeunit 69262 "NB31 Uncovered"
{
    Subtype = Test;

    [Test]
    procedure AttributeNamesPrefix()
    begin
        Export(69390);
    end;

    [Test]
    procedure SharedUriTable()
    begin
        Export(69391);
    end;

    [Test]
    procedure SharedUriNamedRoot()
    begin
        Export(69392);
    end;

    [Test]
    procedure UsedAttributeOnNamed()
    begin
        Export(69393);
    end;

    [Test]
    procedure BothBlankRoot()
    begin
        Export(69394);
    end;

    [Test]
    procedure NamedTableRoot()
    begin
        Export(69395);
    end;

    local procedure Export(Id: Integer)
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
        if Actual.Contains('<:') then
            Error('an element name without a prefix: %1', Actual);
    end;
}
