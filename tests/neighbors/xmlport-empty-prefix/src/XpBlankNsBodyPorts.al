// (c) Imports of a document in the uri of the unused prefix, by direction and node kind. (d) Container text elements with own text
// under a root that names a prefix. The value read is reported by an error from the import trigger.
xmlport 69360 "LT XN1 I D Both Text"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(C) { trigger OnBeforePassVariable() begin C := 'c'; end; trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}
xmlport 69361 "LT XN1 I D Both Blank"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = ''; textelement(C) { NamespacePrefix = ''; trigger OnBeforePassVariable() begin C := 'c'; end; trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}
xmlport 69362 "LT XN1 I G Both Text"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(C) { trigger OnBeforePassVariable() begin C := 'c'; end; trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}
xmlport 69363 "LT XN1 I G Both Blank"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = ''; textelement(C) { NamespacePrefix = ''; trigger OnBeforePassVariable() begin C := 'c'; end; trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}
xmlport 69364 "LT XN1 I D Import Table"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { tableelement(Row; "LT XN1 Buf") { AutoSave = false; fieldelement(F; Row.Id) { trigger OnAfterAssignField() begin Error('got %1', Row.Id); end; } } } }
}
xmlport 69365 "LT XN1 I D Import Table B"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = ''; tableelement(Row; "LT XN1 Buf") { NamespacePrefix = ''; AutoSave = false; fieldelement(F; Row.Id) { NamespacePrefix = ''; trigger OnAfterAssignField() begin Error('got %1', Row.Id); end; } } } }
}
xmlport 69366 "LT XN1 I D Both Table"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { tableelement(Row; "LT XN1 Buf") { AutoSave = false; fieldelement(F; Row.Id) { trigger OnAfterAssignField() begin Error('got %1', Row.Id); end; } } } }
}
xmlport 69367 "LT XN1 I G Import Table"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn'; UseDefaultNamespace = true;
    schema { textelement(Root) { tableelement(Row; "LT XN1 Buf") { AutoSave = false; fieldelement(F; Row.Id) { trigger OnAfterAssignField() begin Error('got %1', Row.Id); end; } } } }
}
xmlport 69368 "LT XN1 I G Both Table B"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = ''; tableelement(Row; "LT XN1 Buf") { NamespacePrefix = ''; AutoSave = false; fieldelement(F; Row.Id) { NamespacePrefix = ''; trigger OnAfterAssignField() begin Error('got %1', Row.Id); end; } } } }
}
xmlport 69369 "LT XN1 I D Import Two"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn', ns2 = 'urn:lt-xn2'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(C) { NamespacePrefix = ''; trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}
xmlport 69370 "LT XN1 I D Import Table Root"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { tableelement(Root; "LT XN1 Buf") { AutoSave = false; fieldelement(F; Root.Id) { trigger OnAfterAssignField() begin Error('got %1', Root.Id); end; } } }
}
xmlport 69371 "LT XN1 I D Import Named Root"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) { NamespacePrefix = ''; trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}
xmlport 69372 "LT XN1 I E Both"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) { NamespacePrefix = ''; trigger OnBeforePassVariable() begin C := 'c'; end; trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}
xmlport 69380 "LT XN1 O ED Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(G) { textelement(C) { trigger OnBeforePassVariable() begin C := 'c'; end; } trigger OnBeforePassVariable() begin G := 'own'; end; } } }
}
xmlport 69381 "LT XN1 O D Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(G) { textelement(C) { trigger OnBeforePassVariable() begin C := 'c'; end; } trigger OnBeforePassVariable() begin G := 'own'; end; } } }
}
xmlport 69382 "LT XN1 O ED RootO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(G) { textelement(C) { trigger OnBeforePassVariable() begin C := 'c'; end; } trigger OnBeforePassVariable() begin G := 'own'; end; } } }
}
xmlport 69383 "LT XN1 O ED Named"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(G) { NamespacePrefix = 'ns1'; textelement(C) { NamespacePrefix = ''; trigger OnBeforePassVariable() begin C := 'c'; end; } trigger OnBeforePassVariable() begin G := 'own'; end; } } }
}
xmlport 69384 "LT XN1 O ED Blank Nested"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(G) { NamespacePrefix = ''; textelement(H) { NamespacePrefix = '';
        textelement(C) { NamespacePrefix = ''; trigger OnBeforePassVariable() begin C := 'c'; end; } trigger OnBeforePassVariable() begin H := 'in&ner'; end; }
        textelement(L) { MinOccurs = Zero; trigger OnBeforePassVariable() begin currXMLport.Skip(); end; } trigger OnBeforePassVariable() begin G := 'own'; end; } } }
}
xmlport 69385 "LT XN1 O ED Root Own"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn'; DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) { trigger OnBeforePassVariable() begin C := 'c'; end; } trigger OnBeforePassVariable() begin Root := 'own'; end; } }
}
xmlport 69386 "LT XN1 O E Root1"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(G) { textelement(C) { trigger OnBeforePassVariable() begin C := 'c'; end; } trigger OnBeforePassVariable() begin G := 'own'; end; } } }
}
