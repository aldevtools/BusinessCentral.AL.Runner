// The ports of XpBlankNsPrefixPorts.al (scratch 12531-cells/app2, ids 69286 to 69293 there) with the values BC 28.5 gives:
// several named prefixes, and one uri for two prefixes, beside a "" entry; an import without Namespaces.
xmlport 69302 "NB31 Two Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(Other) { NamespacePrefix = 'ns2'; }
            textelement(Same) { NamespacePrefix = 'ns1'; }
            textelement(None) { }
        }
    }
}

xmlport 69303 "NB31 Two Root2"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns2';
            textelement(Other) { NamespacePrefix = 'ns1'; }
            textelement(Same) { NamespacePrefix = 'ns2'; }
            textelement(None) { }
        }
    }
}

xmlport 69304 "NB31 OneUri Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(Other) { NamespacePrefix = 'ns2'; }
            textelement(Same) { NamespacePrefix = 'ns1'; }
            textelement(None) { }
        }
    }
}

xmlport 69305 "NB31 OneUri Root2"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns2';
            textelement(Other) { NamespacePrefix = 'ns1'; }
            textelement(Same) { NamespacePrefix = 'ns2'; }
            textelement(None) { }
        }
    }
}

xmlport 69306 "NB31 EUri Root"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn-e';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(Same) { NamespacePrefix = 'ns1'; }
            textelement(None) { }
        }
    }
}

xmlport 69307 "NB31 EUri Plain"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn-e';
    schema
    {
        textelement(Root)
        {
            textelement(Same) { NamespacePrefix = 'ns1'; }
            textelement(None) { }
        }
    }
}

xmlport 69308 "NB31 NoNs Imp B"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    schema { textelement(Root) { NamespacePrefix = ''; textelement(C) { NamespacePrefix = ''; trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}

xmlport 69309 "NB31 NoNs Imp O"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    schema { textelement(Root) { textelement(C) { trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}

codeunit 69263 "NB31 Prefix Cells"
{
    Subtype = Test;

    [Test]
    procedure TwoUrisRootFirst()
    begin
        Export(69302, '<Root xmlns:ns1="urn:lt-xn" xmlns:ns2="urn:lt-xn2" xmlns="urn:lt-xn">|  <ns2:Other />|  <ns1:Same />|  <None />|</Root>|');
    end;

    [Test]
    procedure TwoUrisRootSecond()
    begin
        Export(69303, '<Root xmlns:ns1="urn:lt-xn" xmlns:ns2="urn:lt-xn2" xmlns="urn:lt-xn2">|  <ns1:Other />|  <ns2:Same />|  <None />|</Root>|');
    end;

    [Test]
    procedure OneUriRootFirst()
    begin
        Export(69304, '<Root xmlns:ns1="urn:lt-xn" xmlns:ns2="urn:lt-xn" xmlns="urn:lt-xn">|  <ns2:Other />|  <ns1:Same />|  <None />|</Root>|');
    end;

    [Test]
    procedure OneUriRootSecond()
    begin
        Export(69305, '<Root xmlns:ns1="urn:lt-xn" xmlns:ns2="urn:lt-xn" xmlns="urn:lt-xn">|  <ns1:Other />|  <ns2:Same />|  <None />|</Root>|');
    end;

    [Test]
    procedure EntryUriPrefixedRoot()
    begin
        Export(69306, '<Root xmlns:ns1="urn:lt-xn-e" xmlns="urn:lt-xn-e">|  <ns1:Same />|  <None />|</Root>|');
    end;

    [Test]
    procedure EntryUriPlainRoot()
    begin
        Export(69307, '<Root xmlns:ns1="urn:lt-xn-e" xmlns="urn:lt-xn-e">|  <ns1:Same />|  <None />|</Root>|');
    end;

    [Test]
    procedure NoNamespacesUnprefixed()
    begin
        Import(69308, '<Root><C>x</C></Root>', 'Dialog: got x');
        Import(69309, '<Root><C>x</C></Root>', 'Dialog: got x');
    end;

    [Test]
    procedure NoNamespacesDefaultUri()
    begin
        Import(69308, '<Root xmlns="urn:lt-xn"><C>x</C></Root>', NotFound());
        Import(69309, '<Root xmlns="urn:lt-xn"><C>x</C></Root>', NotFound());
    end;

    [Test]
    procedure NoNamespacesPrefixedRoot()
    begin
        Import(69308, '<ns1:Root xmlns:ns1="urn:lt-xn"><C>x</C></ns1:Root>', NotFound());
        Import(69309, '<ns1:Root xmlns:ns1="urn:lt-xn"><C>x</C></ns1:Root>', NotFound());
    end;

    local procedure NotFound(): Text
    begin
        exit('XmlPortElementNotFound: The element <Root> cannot be found in the object description.');
    end;

    local procedure Export(Id: Integer; Expected: Text)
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
        if Actual <> '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|' + Expected then
            Error('%1 got %2', Id, Actual);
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
        ClearLastError();
        Actual := 'no error';
        if not TryImport(Id, Document) then
            Actual := GetLastErrorCode() + ': ' + GetLastErrorText();
        if Actual <> Expected then
            Error('%1 outcome %2', Id, Actual);
    end;
}
