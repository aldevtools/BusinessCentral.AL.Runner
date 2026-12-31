// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-namespaceprefix-property
// Scope: in-scope
// Fixtures used: objects below, read by codeunit 69221 "LT XN1 Blank Ns Tests"
// Facts: NamespacePrefix = '' against the omitted property (aldevtools/BusinessCentral.AL.Runner#12531), in export with Direction = Export, under every
// namespace setting: N only ns1; U DefaultNamespace unused; D DefaultNamespace used; G UseDefaultNamespace alone; E a "" entry in Namespaces; EU, ED, EG
// the "" entry with U, D, G. Ports per setting: PB/PO = root 'ns1', every node below with '' / without the property; RB/RO = the root too. Every port has
// a text attribute on the root, a text element with an attribute, a table element with a field attribute, a text attribute, a field element, a text
// element and a table element inside it.
// BC versions: 27, 28, 29

// local object: its own schema is under test (this and every xmlport of this file)
xmlport 69220 "LT XN1 N PB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69221 "LT XN1 N PO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69222 "LT XN1 N RB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69223 "LT XN1 N RO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69224 "LT XN1 U PB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69225 "LT XN1 U PO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69226 "LT XN1 U RB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69227 "LT XN1 U RO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69228 "LT XN1 D PB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69229 "LT XN1 D PO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69230 "LT XN1 D RB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69231 "LT XN1 D RO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69232 "LT XN1 G PB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69233 "LT XN1 G PO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69234 "LT XN1 G RB"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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

xmlport 69235 "LT XN1 G RO"
{
    Format = Xml; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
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
