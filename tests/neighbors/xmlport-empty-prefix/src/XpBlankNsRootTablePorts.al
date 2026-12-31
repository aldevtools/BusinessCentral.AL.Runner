// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-namespaceprefix-property
// Scope: in-scope
// Fixtures used: objects below, read by codeunit 69221 "LT XN1 Blank Ns Tests"
// Facts: a table element as the root, with NamespacePrefix = '' on it and on its nodes (TB) or without the property (TO), under each namespace setting
// named in XpBlankNsSettingPorts.al and XpBlankNsEntryPorts.al (aldevtools/BusinessCentral.AL.Runner#12531).
// BC versions: 27, 28, 29

// local object: its own schema is under test (this and every xmlport of this file)
xmlport 69252 "LT XN1 N TB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema { tableelement(Root; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(1)); textattribute(A) { NamespacePrefix = ''; } fieldelement(F; Root.Number) { NamespacePrefix = ''; } } }
}

xmlport 69253 "LT XN1 N TO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema { tableelement(Root; Integer) { SourceTableView = where(Number = const(1)); textattribute(A) { } fieldelement(F; Root.Number) { } } }
}

xmlport 69254 "LT XN1 U TB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = false;
    schema { tableelement(Root; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(1)); textattribute(A) { NamespacePrefix = ''; } fieldelement(F; Root.Number) { NamespacePrefix = ''; } } }
}

xmlport 69255 "LT XN1 U TO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = false;
    schema { tableelement(Root; Integer) { SourceTableView = where(Number = const(1)); textattribute(A) { } fieldelement(F; Root.Number) { } } }
}

xmlport 69256 "LT XN1 D TB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { tableelement(Root; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(1)); textattribute(A) { NamespacePrefix = ''; } fieldelement(F; Root.Number) { NamespacePrefix = ''; } } }
}

xmlport 69257 "LT XN1 D TO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { tableelement(Root; Integer) { SourceTableView = where(Number = const(1)); textattribute(A) { } fieldelement(F; Root.Number) { } } }
}

xmlport 69258 "LT XN1 G TB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    UseDefaultNamespace = true;
    schema { tableelement(Root; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(1)); textattribute(A) { NamespacePrefix = ''; } fieldelement(F; Root.Number) { NamespacePrefix = ''; } } }
}

xmlport 69259 "LT XN1 G TO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    UseDefaultNamespace = true;
    schema { tableelement(Root; Integer) { SourceTableView = where(Number = const(1)); textattribute(A) { } fieldelement(F; Root.Number) { } } }
}

xmlport 69260 "LT XN1 E TB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema { tableelement(Root; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(1)); textattribute(A) { NamespacePrefix = ''; } fieldelement(F; Root.Number) { NamespacePrefix = ''; } } }
}

xmlport 69261 "LT XN1 E TO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema { tableelement(Root; Integer) { SourceTableView = where(Number = const(1)); textattribute(A) { } fieldelement(F; Root.Number) { } } }
}

xmlport 69262 "LT XN1 EU TB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = false;
    schema { tableelement(Root; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(1)); textattribute(A) { NamespacePrefix = ''; } fieldelement(F; Root.Number) { NamespacePrefix = ''; } } }
}

xmlport 69263 "LT XN1 EU TO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = false;
    schema { tableelement(Root; Integer) { SourceTableView = where(Number = const(1)); textattribute(A) { } fieldelement(F; Root.Number) { } } }
}

xmlport 69264 "LT XN1 ED TB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { tableelement(Root; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(1)); textattribute(A) { NamespacePrefix = ''; } fieldelement(F; Root.Number) { NamespacePrefix = ''; } } }
}

xmlport 69265 "LT XN1 ED TO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { tableelement(Root; Integer) { SourceTableView = where(Number = const(1)); textattribute(A) { } fieldelement(F; Root.Number) { } } }
}

xmlport 69266 "LT XN1 EG TB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    UseDefaultNamespace = true;
    schema { tableelement(Root; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(1)); textattribute(A) { NamespacePrefix = ''; } fieldelement(F; Root.Number) { NamespacePrefix = ''; } } }
}

xmlport 69267 "LT XN1 EG TO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    UseDefaultNamespace = true;
    schema { tableelement(Root; Integer) { SourceTableView = where(Number = const(1)); textattribute(A) { } fieldelement(F; Root.Number) { } } }
}
