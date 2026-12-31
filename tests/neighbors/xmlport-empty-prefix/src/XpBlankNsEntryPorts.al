// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-namespaceprefix-property
// Scope: in-scope
// Fixtures used: objects below, read by codeunit 69221 "LT XN1 Blank Ns Tests"
// Facts: the ports of XpBlankNsSettingPorts.al with a "" entry in Namespaces (aldevtools/BusinessCentral.AL.Runner#12531): E alone, EU with an unused
// DefaultNamespace, ED with a used one, EG with UseDefaultNamespace alone. PB/PO = root 'ns1', every node below with '' / without; RB/RO = the root too.
// BC versions: 27, 28, 29

// local object: its own schema is under test (this and every xmlport of this file)
xmlport 69236 "LT XN1 E PB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textattribute(RA) { NamespacePrefix = ''; }
            textelement(T) { NamespacePrefix = ''; textattribute(TA) { NamespacePrefix = ''; } }
            tableelement(R; Integer)
            {
                NamespacePrefix = ''; SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { NamespacePrefix = ''; }
                textattribute(RTA) { NamespacePrefix = ''; }
                fieldelement(F; R.Number) { NamespacePrefix = ''; }
                textelement(I) { NamespacePrefix = ''; }
                tableelement(S; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { NamespacePrefix = ''; } }
            }
        }
    }
}

xmlport 69237 "LT XN1 E PO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textattribute(RA) { }
            textelement(T) { textattribute(TA) { } }
            tableelement(R; Integer)
            {
                SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { }
                textattribute(RTA) { }
                fieldelement(F; R.Number) { }
                textelement(I) { }
                tableelement(S; Integer) { SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { } }
            }
        }
    }
}

xmlport 69238 "LT XN1 E RB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = '';
            textattribute(RA) { NamespacePrefix = ''; }
            textelement(T) { NamespacePrefix = ''; textattribute(TA) { NamespacePrefix = ''; } }
            tableelement(R; Integer)
            {
                NamespacePrefix = ''; SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { NamespacePrefix = ''; }
                textattribute(RTA) { NamespacePrefix = ''; }
                fieldelement(F; R.Number) { NamespacePrefix = ''; }
                textelement(I) { NamespacePrefix = ''; }
                tableelement(S; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { NamespacePrefix = ''; } }
            }
        }
    }
}

xmlport 69239 "LT XN1 E RO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema
    {
        textelement(Root)
        {
            textattribute(RA) { }
            textelement(T) { textattribute(TA) { } }
            tableelement(R; Integer)
            {
                SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { }
                textattribute(RTA) { }
                fieldelement(F; R.Number) { }
                textelement(I) { }
                tableelement(S; Integer) { SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { } }
            }
        }
    }
}

xmlport 69240 "LT XN1 EU PB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = false;
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textattribute(RA) { NamespacePrefix = ''; }
            textelement(T) { NamespacePrefix = ''; textattribute(TA) { NamespacePrefix = ''; } }
            tableelement(R; Integer)
            {
                NamespacePrefix = ''; SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { NamespacePrefix = ''; }
                textattribute(RTA) { NamespacePrefix = ''; }
                fieldelement(F; R.Number) { NamespacePrefix = ''; }
                textelement(I) { NamespacePrefix = ''; }
                tableelement(S; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { NamespacePrefix = ''; } }
            }
        }
    }
}

xmlport 69241 "LT XN1 EU PO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = false;
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textattribute(RA) { }
            textelement(T) { textattribute(TA) { } }
            tableelement(R; Integer)
            {
                SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { }
                textattribute(RTA) { }
                fieldelement(F; R.Number) { }
                textelement(I) { }
                tableelement(S; Integer) { SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { } }
            }
        }
    }
}

xmlport 69242 "LT XN1 EU RB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = false;
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = '';
            textattribute(RA) { NamespacePrefix = ''; }
            textelement(T) { NamespacePrefix = ''; textattribute(TA) { NamespacePrefix = ''; } }
            tableelement(R; Integer)
            {
                NamespacePrefix = ''; SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { NamespacePrefix = ''; }
                textattribute(RTA) { NamespacePrefix = ''; }
                fieldelement(F; R.Number) { NamespacePrefix = ''; }
                textelement(I) { NamespacePrefix = ''; }
                tableelement(S; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { NamespacePrefix = ''; } }
            }
        }
    }
}

xmlport 69243 "LT XN1 EU RO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = false;
    schema
    {
        textelement(Root)
        {
            textattribute(RA) { }
            textelement(T) { textattribute(TA) { } }
            tableelement(R; Integer)
            {
                SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { }
                textattribute(RTA) { }
                fieldelement(F; R.Number) { }
                textelement(I) { }
                tableelement(S; Integer) { SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { } }
            }
        }
    }
}

xmlport 69244 "LT XN1 ED PB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textattribute(RA) { NamespacePrefix = ''; }
            textelement(T) { NamespacePrefix = ''; textattribute(TA) { NamespacePrefix = ''; } }
            tableelement(R; Integer)
            {
                NamespacePrefix = ''; SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { NamespacePrefix = ''; }
                textattribute(RTA) { NamespacePrefix = ''; }
                fieldelement(F; R.Number) { NamespacePrefix = ''; }
                textelement(I) { NamespacePrefix = ''; }
                tableelement(S; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { NamespacePrefix = ''; } }
            }
        }
    }
}

xmlport 69245 "LT XN1 ED PO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textattribute(RA) { }
            textelement(T) { textattribute(TA) { } }
            tableelement(R; Integer)
            {
                SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { }
                textattribute(RTA) { }
                fieldelement(F; R.Number) { }
                textelement(I) { }
                tableelement(S; Integer) { SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { } }
            }
        }
    }
}

xmlport 69246 "LT XN1 ED RB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = '';
            textattribute(RA) { NamespacePrefix = ''; }
            textelement(T) { NamespacePrefix = ''; textattribute(TA) { NamespacePrefix = ''; } }
            tableelement(R; Integer)
            {
                NamespacePrefix = ''; SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { NamespacePrefix = ''; }
                textattribute(RTA) { NamespacePrefix = ''; }
                fieldelement(F; R.Number) { NamespacePrefix = ''; }
                textelement(I) { NamespacePrefix = ''; }
                tableelement(S; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { NamespacePrefix = ''; } }
            }
        }
    }
}

xmlport 69247 "LT XN1 ED RO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema
    {
        textelement(Root)
        {
            textattribute(RA) { }
            textelement(T) { textattribute(TA) { } }
            tableelement(R; Integer)
            {
                SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { }
                textattribute(RTA) { }
                fieldelement(F; R.Number) { }
                textelement(I) { }
                tableelement(S; Integer) { SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { } }
            }
        }
    }
}

xmlport 69248 "LT XN1 EG PB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    UseDefaultNamespace = true;
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textattribute(RA) { NamespacePrefix = ''; }
            textelement(T) { NamespacePrefix = ''; textattribute(TA) { NamespacePrefix = ''; } }
            tableelement(R; Integer)
            {
                NamespacePrefix = ''; SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { NamespacePrefix = ''; }
                textattribute(RTA) { NamespacePrefix = ''; }
                fieldelement(F; R.Number) { NamespacePrefix = ''; }
                textelement(I) { NamespacePrefix = ''; }
                tableelement(S; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { NamespacePrefix = ''; } }
            }
        }
    }
}

xmlport 69249 "LT XN1 EG PO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    UseDefaultNamespace = true;
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textattribute(RA) { }
            textelement(T) { textattribute(TA) { } }
            tableelement(R; Integer)
            {
                SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { }
                textattribute(RTA) { }
                fieldelement(F; R.Number) { }
                textelement(I) { }
                tableelement(S; Integer) { SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { } }
            }
        }
    }
}

xmlport 69250 "LT XN1 EG RB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    UseDefaultNamespace = true;
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = '';
            textattribute(RA) { NamespacePrefix = ''; }
            textelement(T) { NamespacePrefix = ''; textattribute(TA) { NamespacePrefix = ''; } }
            tableelement(R; Integer)
            {
                NamespacePrefix = ''; SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { NamespacePrefix = ''; }
                textattribute(RTA) { NamespacePrefix = ''; }
                fieldelement(F; R.Number) { NamespacePrefix = ''; }
                textelement(I) { NamespacePrefix = ''; }
                tableelement(S; Integer) { NamespacePrefix = ''; SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { NamespacePrefix = ''; } }
            }
        }
    }
}

xmlport 69251 "LT XN1 EG RO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    UseDefaultNamespace = true;
    schema
    {
        textelement(Root)
        {
            textattribute(RA) { }
            textelement(T) { textattribute(TA) { } }
            tableelement(R; Integer)
            {
                SourceTableView = where(Number = const(1));
                fieldattribute(FA; R.Number) { }
                textattribute(RTA) { }
                fieldelement(F; R.Number) { }
                textelement(I) { }
                tableelement(S; Integer) { SourceTableView = where(Number = const(2)); fieldelement(G; S.Number) { } }
            }
        }
    }
}
