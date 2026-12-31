// Exports with several named prefixes: root on each of them, '' or omitted; children on each prefix, '' and omitted, also below a
// child that names a prefix. E = "" entry, U = DefaultNamespace unused, D = DefaultNamespace used, G = UseDefaultNamespace alone.
xmlport 69320 "LT XN1 C E3 Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn3';
    schema { textelement(Root) { NamespacePrefix = 'ns1';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { }
        textelement(G) { NamespacePrefix = 'ns2'; textelement(GN) { NamespacePrefix = 'ns3'; } textelement(GB) { NamespacePrefix = ''; } textelement(GO) { } } } }
}
xmlport 69321 "LT XN1 C E3 Root3"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn3';
    schema { textelement(Root) { NamespacePrefix = 'ns3';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69322 "LT XN1 C E3 RootB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn3';
    schema { textelement(Root) { NamespacePrefix = '';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { }
        textelement(G) { NamespacePrefix = 'ns2'; textelement(GN) { NamespacePrefix = 'ns3'; } textelement(GB) { NamespacePrefix = ''; } textelement(GO) { } } } }
}
xmlport 69323 "LT XN1 C E3 RootO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn3';
    schema { textelement(Root) {
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { }
        textelement(G) { NamespacePrefix = 'ns2'; textelement(GN) { NamespacePrefix = 'ns3'; } textelement(GB) { NamespacePrefix = ''; } textelement(GO) { } } } }
}
xmlport 69324 "LT XN1 C E4 Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn', ns4 = 'urn:lt-xn4';
    schema { textelement(Root) { NamespacePrefix = 'ns1';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; } textelement(N4) { NamespacePrefix = 'ns4'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69325 "LT XN1 C E4 Root4"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn2', ns4 = 'urn:lt-xn4';
    schema { textelement(Root) { NamespacePrefix = 'ns4';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; } textelement(N4) { NamespacePrefix = 'ns4'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69326 "LT XN1 C E4 RootB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn2', ns4 = 'urn:lt-xn4';
    schema { textelement(Root) { NamespacePrefix = '';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; } textelement(N4) { NamespacePrefix = 'ns4'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69327 "LT XN1 C E2 Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2';
    schema { textelement(Root) { NamespacePrefix = 'ns1';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69328 "LT XN1 C E2 Root2"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = 'ns2';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69329 "LT XN1 C E2 RootB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2';
    schema { textelement(Root) { NamespacePrefix = '';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69330 "LT XN1 C E1 RootB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = ''; textelement(N1) { NamespacePrefix = 'ns1'; } textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69331 "LT XN1 C EUri1 Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn-e';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(N1) { NamespacePrefix = 'ns1'; } textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69332 "LT XN1 C EUri1 RootB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn-e';
    schema { textelement(Root) { NamespacePrefix = ''; textelement(N1) { NamespacePrefix = 'ns1'; } textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69333 "LT XN1 C EUri3 Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn-e', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn-e';
    schema { textelement(Root) { NamespacePrefix = 'ns1';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69334 "LT XN1 C EUri3 Root2"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn-e', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn-e';
    schema { textelement(Root) { NamespacePrefix = 'ns2';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69335 "LT XN1 C EUri3 RootB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn-e', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn-e';
    schema { textelement(Root) { NamespacePrefix = '';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69336 "LT XN1 C E3 Table"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn3';
    schema { textelement(Root) { NamespacePrefix = 'ns1';
        tableelement(RN; Integer) { NamespacePrefix = 'ns2'; SourceTableView = where(Number = const(1));
            fieldattribute(K; RN.Number) { NamespacePrefix = ''; } fieldelement(F1; RN.Number) { NamespacePrefix = 'ns1'; } fieldelement(F3; RN.Number) { NamespacePrefix = 'ns3'; }
            fieldelement(FB; RN.Number) { NamespacePrefix = ''; } fieldelement(FO; RN.Number) { } }
        tableelement(RB; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(2));
            fieldelement(BN; RB.Number) { NamespacePrefix = 'ns2'; } fieldelement(BB; RB.Number) { NamespacePrefix = ''; } } } }
}
xmlport 69337 "LT XN1 C E1 Table Root"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema { tableelement(Root; Integer) { NamespacePrefix = 'ns1'; SourceTableView = where(Number = const(1));
        fieldelement(FN; Root.Number) { NamespacePrefix = 'ns1'; } fieldelement(FB; Root.Number) { NamespacePrefix = ''; } fieldelement(FO; Root.Number) { } } }
}
xmlport 69338 "LT XN1 C E3 Table RootB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn3';
    schema { tableelement(Root; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(1));
        fieldelement(F1; Root.Number) { NamespacePrefix = 'ns1'; } fieldelement(F3; Root.Number) { NamespacePrefix = 'ns3'; }
        fieldelement(FB; Root.Number) { NamespacePrefix = ''; } fieldelement(FO; Root.Number) { } } }
}
xmlport 69340 "LT XN1 C N3 Root3"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn3';
    schema { textelement(Root) { NamespacePrefix = 'ns3';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69341 "LT XN1 C N3 RootB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = '';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69342 "LT XN1 C U2 Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = false;
    schema { textelement(Root) { NamespacePrefix = 'ns1';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69343 "LT XN1 C D3 Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn3'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = 'ns1';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { }
        textelement(G) { NamespacePrefix = 'ns2'; textelement(GN) { NamespacePrefix = 'ns3'; } textelement(GB) { NamespacePrefix = ''; } textelement(GO) { } } } }
}
xmlport 69344 "LT XN1 C D2 RootB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = '';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69345 "LT XN1 C G2 Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = 'ns1';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69346 "LT XN1 C EU2 Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = false;
    schema { textelement(Root) { NamespacePrefix = 'ns1';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69347 "LT XN1 C EU2 RootB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = false;
    schema { textelement(Root) { NamespacePrefix = '';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69348 "LT XN1 C ED3 Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn3'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = 'ns1';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { }
        textelement(G) { NamespacePrefix = 'ns2'; textelement(GN) { NamespacePrefix = 'ns3'; } textelement(GB) { NamespacePrefix = ''; } textelement(GO) { } } } }
}
xmlport 69349 "LT XN1 C ED3 RootB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2', ns3 = 'urn:lt-xn3'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = '';
        textelement(N1) { NamespacePrefix = 'ns1'; } textelement(N2) { NamespacePrefix = 'ns2'; } textelement(N3) { NamespacePrefix = 'ns3'; }
        textelement(B) { NamespacePrefix = ''; } textelement(O) { }
        textelement(G) { NamespacePrefix = 'ns2'; textelement(GN) { NamespacePrefix = 'ns3'; } textelement(GB) { NamespacePrefix = ''; } textelement(GO) { } } } }
}
xmlport 69350 "LT XN1 C ED1 Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(N1) { NamespacePrefix = 'ns1'; } textelement(B) { NamespacePrefix = ''; } textelement(O) { } } }
}
xmlport 69351 "LT XN1 C ED Table"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = 'ns1';
        tableelement(RN; Integer) { NamespacePrefix = 'ns2'; SourceTableView = where(Number = const(1));
            fieldelement(F1; RN.Number) { NamespacePrefix = 'ns1'; } fieldelement(FB; RN.Number) { NamespacePrefix = ''; } fieldelement(FO; RN.Number) { } }
        tableelement(RB; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(2));
            fieldelement(BN; RB.Number) { NamespacePrefix = 'ns2'; } fieldelement(BB; RB.Number) { NamespacePrefix = ''; } } } }
}
xmlport 69352 "LT XN1 C D1 Table Root"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { tableelement(Root; Integer) { NamespacePrefix = 'ns1'; SourceTableView = where(Number = const(1));
        fieldelement(FN; Root.Number) { NamespacePrefix = 'ns1'; } fieldelement(FB; Root.Number) { NamespacePrefix = ''; } fieldelement(FO; Root.Number) { } } }
}
