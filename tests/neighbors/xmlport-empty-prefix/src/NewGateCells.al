// The edges of the two namespace rules: an optional node, four named prefixes, a `""` entry without a blank node, and a
// reader error that names a later element below depth 1.
xmlport 69396 "NB31 G Optional Node"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) { NamespacePrefix = ''; MinOccurs = Zero; } } }
}
xmlport 69397 "NB31 G Four Prefixes"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn1', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn3', ns4 = 'urn:lt-xn4';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) { NamespacePrefix = ''; } } }
}
xmlport 69398 "NB31 G Entry Named Root"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) { NamespacePrefix = 'ns1'; } } }
}
xmlport 69399 "NB31 G Deep Next Sibling"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) { NamespacePrefix = 'ns1'; textelement(D) { } textelement(E) { NamespacePrefix = 'ns1'; } textelement(F) { NamespacePrefix = ''; } } } }
}

codeunit 69265 "NB31 New Gate"
{
    Subtype = Test;

    [Test]
    procedure OptionalNode()
    begin
        Export(69396);
    end;

    [Test]
    procedure FourPrefixes()
    begin
        Export(69397);
    end;

    [Test]
    procedure EntryAndNamedRootWithoutBlank()
    begin
        Export(69398);
    end;

    [Test]
    procedure DeepNextSiblingImport()
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
    begin
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText('<ns1:Root xmlns:ns1="urn:lt-xn"><ns1:C><D/><ns1:E/><F/></ns1:C></ns1:Root>');
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(69399, InS);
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
        Error('document: %1', Actual);
    end;
}
