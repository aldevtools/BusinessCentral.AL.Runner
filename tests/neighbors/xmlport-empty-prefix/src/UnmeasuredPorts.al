// Ports that no BC cell has: main's answer, or a refusal where main writes an element name without a prefix before its colon.
xmlport 69295 "NB31 Entry Several Blank"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn-2';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(C) { NamespacePrefix = ''; trigger OnBeforePassVariable() begin C := 'c'; end; }
            textelement(D) { NamespacePrefix = 'ns2'; trigger OnBeforePassVariable() begin D := 'd'; end; }
        }
    }
}

xmlport 69296 "NB31 Entry Several"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn-2';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(C) { trigger OnBeforePassVariable() begin C := 'c'; end; }
            textelement(D) { NamespacePrefix = 'ns2'; trigger OnBeforePassVariable() begin D := 'd'; end; }
        }
    }
}

xmlport 69297 "NB31 Entry Both Blank"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(C) { NamespacePrefix = ''; trigger OnBeforePassVariable() begin C := 'c'; end; }
        }
    }
}

xmlport 69298 "NB31 No Namespaces Import"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            textelement(C) { NamespacePrefix = ''; trigger OnAfterAssignVariable() begin Error('got %1', C); end; }
        }
    }
}

xmlport 69299 "NB31 Entry Used Named Child"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d';
    UseDefaultNamespace = true;
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(C) { NamespacePrefix = 'ns1'; trigger OnBeforePassVariable() begin C := 'c'; end; }
            textelement(D) { NamespacePrefix = ''; trigger OnBeforePassVariable() begin D := 'd'; end; }
        }
    }
}

xmlport 69300 "NB31 Entry Used Own Text"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d';
    UseDefaultNamespace = true;
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(G)
            {
                textelement(C) { trigger OnBeforePassVariable() begin C := 'c'; end; }
                trigger OnBeforePassVariable() begin G := 'own'; end;
            }
        }
    }
}

xmlport 69301 "NB31 Entry Named Table Root"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema
    {
        tableelement(Root; Integer)
        {
            NamespacePrefix = 'ns1'; SourceTableView = where(Number = const(1));
            fieldelement(F; Root.Number) { NamespacePrefix = ''; }
        }
    }
}

xmlport 69310 "NB31 Unused Several"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn-2';
    DefaultNamespace = 'urn:lt-xn-d';
    UseDefaultNamespace = false;
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(C) { NamespacePrefix = ''; trigger OnBeforePassVariable() begin C := 'c'; end; }
            textelement(D) { NamespacePrefix = 'ns2'; trigger OnBeforePassVariable() begin D := 'd'; end; }
        }
    }
}

xmlport 69311 "NB31 Several Plain Root"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn-2';
    schema
    {
        textelement(Root)
        {
            textelement(C) { NamespacePrefix = ''; trigger OnBeforePassVariable() begin C := 'c'; end; }
            textelement(D) { NamespacePrefix = 'ns2'; trigger OnBeforePassVariable() begin D := 'd'; end; }
        }
    }
}

xmlport 69312 "NB31 Several Shared Uri"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn-e', ns2 = 'urn:lt-xn-2';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(C) { NamespacePrefix = ''; trigger OnBeforePassVariable() begin C := 'c'; end; }
        }
    }
}

xmlport 69313 "NB31 Used Named Table Root"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d';
    UseDefaultNamespace = true;
    schema
    {
        tableelement(Root; Integer)
        {
            NamespacePrefix = 'ns1'; SourceTableView = where(Number = const(1));
            fieldelement(F; Root.Number) { NamespacePrefix = ''; }
        }
    }
}

xmlport 69314 "NB31 Used Import Named Root"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d';
    UseDefaultNamespace = true;
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(C) { NamespacePrefix = ''; trigger OnAfterAssignVariable() begin Error('got %1', C); end; }
        }
    }
}

codeunit 69262 "NB31 Unmeasured"
{
    Subtype = Test;

    [Test]
    procedure SeveralPlainRoot()
    begin
        Export(Xmlport::"NB31 Several Plain Root", '');
    end;

    [Test]
    procedure SeveralSharedUri()
    begin
        Export(Xmlport::"NB31 Several Shared Uri", '');
    end;

    [Test]
    procedure UsedNamedTableRoot()
    begin
        Export(Xmlport::"NB31 Used Named Table Root", '');
    end;

    [Test]
    procedure UsedImportNamedRoot()
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
    begin
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText('<Root><C>x</C></Root>');
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(Xmlport::"NB31 Used Import Named Root", InS);
    end;

    [Test]
    procedure EntrySeveralBlank()
    begin
        Export(Xmlport::"NB31 Entry Several Blank", '<Root xmlns:ns1="urn:lt-xn" xmlns:ns2="urn:lt-xn-2" xmlns="urn:lt-xn">|  <C>c</C>|  <ns2:D>d</ns2:D>|</Root>|');
    end;

    [Test]
    procedure EntrySeveral()
    begin
        Export(Xmlport::"NB31 Entry Several", '<Root xmlns:ns1="urn:lt-xn" xmlns:ns2="urn:lt-xn-2" xmlns="urn:lt-xn">|  <C>c</C>|  <ns2:D>d</ns2:D>|</Root>|');
    end;

    [Test]
    procedure EntryBothBlank()
    begin
        Export(Xmlport::"NB31 Entry Both Blank", '');
    end;

    [Test]
    procedure NoNamespacesImport()
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
    begin
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText('<Root><C>x</C></Root>');
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        asserterror Xmlport.Import(Xmlport::"NB31 No Namespaces Import", InS);
        if GetLastErrorText() <> 'got x' then
            Error('outcome %1', GetLastErrorText());
    end;

    [Test]
    procedure UnusedSeveral()
    begin
        Export(Xmlport::"NB31 Unused Several", '');
    end;

    [Test]
    procedure EntryUsedNamedChild()
    begin
        Export(Xmlport::"NB31 Entry Used Named Child", '<Root xmlns:ns1="urn:lt-xn" xmlns="urn:lt-xn">|  <ns1:C>c</ns1:C>|  <D xmlns="urn:lt-xn-d">d</D>|</Root>|');
    end;

    [Test]
    procedure EntryUsedOwnText()
    begin
        Export(Xmlport::"NB31 Entry Used Own Text", '');
    end;

    [Test]
    procedure EntryNamedTableRoot()
    begin
        Export(Xmlport::"NB31 Entry Named Table Root", '');
    end;

    local procedure Export(Id: Integer; Part: Text)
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
        if not Actual.Contains(Part) then
            Error('got %1', Actual);
    end;
}
