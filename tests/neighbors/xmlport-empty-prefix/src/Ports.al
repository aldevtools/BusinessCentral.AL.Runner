// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-namespaceprefix-property
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); objects below, read by codeunit 91836 "LT Y17 Xp Ns Tests"
// Facts: NamespacePrefix = '' on the nodes of an Xml port (aldevtools/BusinessCentral.AL.Runner#12531). Export cells: text elements, a group and its children,
// a table element, field elements, text and field attributes, and a text element or table element as the root, each beside a node or a port without the
// property. Under DefaultNamespace, UseDefaultNamespace and a "" entry in Namespaces: text elements, a table element, field elements and a text element
// root. Import cells: a child or a table element below a prefixed root, and a child below an unprefixed root, each beside the port without the property.
// Not here: a port without Namespaces; an undeclared prefix (tests/al-language/language/namespaces/general/DgXmlPortLeadsLanguage.al).
// BC versions: 27, 28, 29

// local object: its own schema is under test (text elements with an empty prefix)
xmlport 69200 "LT XN0 Elements"
{
    Format = Xml;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';

    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(Blank)
            {
                NamespacePrefix = '';
                trigger OnBeforePassVariable()
                begin
                    Blank := 'blank';
                end;
            }
            textelement(Omitted)
            {
                trigger OnBeforePassVariable()
                begin
                    Omitted := 'omitted';
                end;
            }
            textelement(Prefixed)
            {
                NamespacePrefix = 'ns1';
                trigger OnBeforePassVariable()
                begin
                    Prefixed := 'prefixed';
                end;
            }
            textelement(Grp)
            {
                NamespacePrefix = '';
                textelement(InnerOmitted)
                {
                    trigger OnBeforePassVariable()
                    begin
                        InnerOmitted := 'inneromitted';
                    end;
                }
                textelement(InnerPrefixed)
                {
                    NamespacePrefix = 'ns1';
                    trigger OnBeforePassVariable()
                    begin
                        InnerPrefixed := 'innerprefixed';
                    end;
                }
                textelement(InnerBlank)
                {
                    NamespacePrefix = '';
                    trigger OnBeforePassVariable()
                    begin
                        InnerBlank := 'innerblank';
                    end;
                }
            }
        }
    }
}

// local object: its own schema is under test (table element, field nodes and attributes with an empty prefix)
xmlport 69201 "LT XN0 Table"
{
    Format = Xml;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';

    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            tableelement(RowBlank; Integer)
            {
                NamespacePrefix = '';
                SourceTableView = where(Number = const(1));
                textattribute(TextAttBlank)
                {
                    NamespacePrefix = '';
                    trigger OnBeforePassVariable()
                    begin
                        TextAttBlank := 'textattblank';
                    end;
                }
                textattribute(TextAttPrefixed)
                {
                    NamespacePrefix = 'ns1';
                    trigger OnBeforePassVariable()
                    begin
                        TextAttPrefixed := 'textattprefixed';
                    end;
                }
                fieldattribute(FldAttBlank; RowBlank.Number) { NamespacePrefix = ''; }
                fieldattribute(FldAttOmitted; RowBlank.Number) { }
                fieldattribute(FldAttPrefixed; RowBlank.Number) { NamespacePrefix = 'ns1'; }
                fieldelement(FldBlank; RowBlank.Number) { NamespacePrefix = ''; }
                fieldelement(FldOmitted; RowBlank.Number) { }
                fieldelement(FldPrefixed; RowBlank.Number) { NamespacePrefix = 'ns1'; }
                textelement(TextPrefixed)
                {
                    NamespacePrefix = 'ns1';
                    trigger OnBeforePassVariable()
                    begin
                        TextPrefixed := 'textprefixed';
                    end;
                }
            }
            tableelement(RowOmitted; Integer)
            {
                SourceTableView = where(Number = const(2));
                fieldelement(FldBlank2; RowOmitted.Number) { NamespacePrefix = ''; }
                fieldelement(FldOmitted2; RowOmitted.Number) { }
            }
            textelement(After)
            {
                trigger OnBeforePassVariable()
                begin
                    After := 'after';
                end;
            }
        }
    }
}

// local object: its own schema is under test (text element root with an empty prefix)
xmlport 69202 "LT XN0 Root Text"
{
    Format = Xml;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';

    schema
    {
        textelement(Root)
        {
            NamespacePrefix = '';
            textelement(Prefixed)
            {
                NamespacePrefix = 'ns1';
                trigger OnBeforePassVariable()
                begin
                    Prefixed := 'prefixed';
                end;
            }
            textelement(Omitted)
            {
                trigger OnBeforePassVariable()
                begin
                    Omitted := 'omitted';
                end;
            }
            textelement(Blank)
            {
                NamespacePrefix = '';
                trigger OnBeforePassVariable()
                begin
                    Blank := 'blank';
                end;
            }
        }
    }
}

// local object: its own schema is under test (table element root with an empty prefix)
xmlport 69203 "LT XN0 Root Table"
{
    Format = Xml;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';

    schema
    {
        tableelement(Root; Integer)
        {
            NamespacePrefix = '';
            SourceTableView = where(Number = const(1));
            fieldelement(FldPrefixed; Root.Number) { NamespacePrefix = 'ns1'; }
            fieldelement(FldOmitted; Root.Number) { }
            fieldelement(FldBlank; Root.Number) { NamespacePrefix = ''; }
        }
    }
}

// local object: its own port properties are under test (default namespace settings)
xmlport 69204 "LT XN0 Def Unused"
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
            textelement(Blank)
            {
                NamespacePrefix = '';
                trigger OnBeforePassVariable()
                begin
                    Blank := 'blank';
                end;
            }
            textelement(Omitted)
            {
                trigger OnBeforePassVariable()
                begin
                    Omitted := 'omitted';
                end;
            }
            textelement(Prefixed)
            {
                NamespacePrefix = 'ns1';
                trigger OnBeforePassVariable()
                begin
                    Prefixed := 'prefixed';
                end;
            }
            tableelement(RowBlank; Integer)
            {
                NamespacePrefix = '';
                SourceTableView = where(Number = const(1));
                fieldelement(FldBlank; RowBlank.Number) { NamespacePrefix = ''; }
                fieldelement(FldOmitted; RowBlank.Number) { }
            }
        }
    }
}

// local object: its own port properties are under test (default namespace settings)
xmlport 69205 "LT XN0 Def Used"
{
    Format = Xml;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d';
    UseDefaultNamespace = true;

    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(Blank)
            {
                NamespacePrefix = '';
                trigger OnBeforePassVariable()
                begin
                    Blank := 'blank';
                end;
            }
            textelement(Omitted)
            {
                trigger OnBeforePassVariable()
                begin
                    Omitted := 'omitted';
                end;
            }
            textelement(Prefixed)
            {
                NamespacePrefix = 'ns1';
                trigger OnBeforePassVariable()
                begin
                    Prefixed := 'prefixed';
                end;
            }
            tableelement(RowBlank; Integer)
            {
                NamespacePrefix = '';
                SourceTableView = where(Number = const(1));
                fieldelement(FldBlank; RowBlank.Number) { NamespacePrefix = ''; }
                fieldelement(FldOmitted; RowBlank.Number) { }
            }
        }
    }
}

// local object: its own port properties are under test (default namespace settings)
xmlport 69206 "LT XN0 Def Generated"
{
    Format = Xml;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    UseDefaultNamespace = true;

    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            textelement(Blank)
            {
                NamespacePrefix = '';
                trigger OnBeforePassVariable()
                begin
                    Blank := 'blank';
                end;
            }
            textelement(Omitted)
            {
                trigger OnBeforePassVariable()
                begin
                    Omitted := 'omitted';
                end;
            }
            textelement(Prefixed)
            {
                NamespacePrefix = 'ns1';
                trigger OnBeforePassVariable()
                begin
                    Prefixed := 'prefixed';
                end;
            }
            tableelement(RowBlank; Integer)
            {
                NamespacePrefix = '';
                SourceTableView = where(Number = const(1));
                fieldelement(FldBlank; RowBlank.Number) { NamespacePrefix = ''; }
                fieldelement(FldOmitted; RowBlank.Number) { }
            }
        }
    }
}

// local object: its own port properties are under test (default namespace settings)
xmlport 69207 "LT XN0 Empty Entry"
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
            textelement(Blank)
            {
                NamespacePrefix = '';
                trigger OnBeforePassVariable()
                begin
                    Blank := 'blank';
                end;
            }
            textelement(Omitted)
            {
                trigger OnBeforePassVariable()
                begin
                    Omitted := 'omitted';
                end;
            }
            textelement(Prefixed)
            {
                NamespacePrefix = 'ns1';
                trigger OnBeforePassVariable()
                begin
                    Prefixed := 'prefixed';
                end;
            }
            tableelement(RowBlank; Integer)
            {
                NamespacePrefix = '';
                SourceTableView = where(Number = const(1));
                fieldelement(FldBlank; RowBlank.Number) { NamespacePrefix = ''; }
                fieldelement(FldOmitted; RowBlank.Number) { }
            }
        }
    }
}

// local object: its own port properties are under test (default namespace settings)
xmlport 69208 "LT XN0 Def Root Blank"
{
    Format = Xml;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d';
    UseDefaultNamespace = true;

    schema
    {
        textelement(Root)
        {
            NamespacePrefix = '';
            textelement(Blank)
            {
                NamespacePrefix = '';
                trigger OnBeforePassVariable()
                begin
                    Blank := 'blank';
                end;
            }
            textelement(Omitted)
            {
                trigger OnBeforePassVariable()
                begin
                    Omitted := 'omitted';
                end;
            }
            textelement(Prefixed)
            {
                NamespacePrefix = 'ns1';
                trigger OnBeforePassVariable()
                begin
                    Prefixed := 'prefixed';
                end;
            }
            tableelement(RowBlank; Integer)
            {
                NamespacePrefix = '';
                SourceTableView = where(Number = const(1));
                fieldelement(FldBlank; RowBlank.Number) { NamespacePrefix = ''; }
                fieldelement(FldOmitted; RowBlank.Number) { }
            }
        }
    }
}

// local object: its own port properties are under test (default namespace settings)
xmlport 69209 "LT XN0 Entry Root Blank"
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
            NamespacePrefix = '';
            textelement(Blank)
            {
                NamespacePrefix = '';
                trigger OnBeforePassVariable()
                begin
                    Blank := 'blank';
                end;
            }
            textelement(Omitted)
            {
                trigger OnBeforePassVariable()
                begin
                    Omitted := 'omitted';
                end;
            }
            textelement(Prefixed)
            {
                NamespacePrefix = 'ns1';
                trigger OnBeforePassVariable()
                begin
                    Prefixed := 'prefixed';
                end;
            }
            tableelement(RowBlank; Integer)
            {
                NamespacePrefix = '';
                SourceTableView = where(Number = const(1));
                fieldelement(FldBlank; RowBlank.Number) { NamespacePrefix = ''; }
                fieldelement(FldOmitted; RowBlank.Number) { }
            }
        }
    }
}

// local object: its own schema is under test (import with an empty or omitted prefix)
xmlport 69210 "LT XN0 Imp Blank"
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
            NamespacePrefix = 'ns1';
            textelement(Child)
            {
                NamespacePrefix = '';

                trigger OnAfterAssignVariable()
                begin
                    Error('got %1', Child);
                end;
            }
        }
    }
}

// local object: its own schema is under test (import with an empty or omitted prefix)
xmlport 69211 "LT XN0 Imp Omitted"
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
            NamespacePrefix = 'ns1';
            textelement(Child)
            {

                trigger OnAfterAssignVariable()
                begin
                    Error('got %1', Child);
                end;
            }
        }
    }
}

// local object: its own schema is under test (import with an empty or omitted prefix)
xmlport 69212 "LT XN0 Imp Prefixed"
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
            NamespacePrefix = 'ns1';
            textelement(Child)
            {
                NamespacePrefix = 'ns1';

                trigger OnAfterAssignVariable()
                begin
                    Error('got %1', Child);
                end;
            }
        }
    }
}

// local object: its own schema is under test (import with an empty or omitted prefix)
xmlport 69213 "LT XN0 Imp Root Blank"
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
            NamespacePrefix = '';
            textelement(Child)
            {
                NamespacePrefix = '';

                trigger OnAfterAssignVariable()
                begin
                    Error('got %1', Child);
                end;
            }
        }
    }
}

// local object: its own schema is under test (import with an empty or omitted prefix)
xmlport 69214 "LT XN0 Imp Root Omitted"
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
            textelement(Child)
            {

                trigger OnAfterAssignVariable()
                begin
                    Error('got %1', Child);
                end;
            }
        }
    }
}

// local object: its own schema is under test (import with an empty or omitted prefix)
xmlport 69215 "LT XN0 Imp Table Blank"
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
            NamespacePrefix = 'ns1';
            tableelement(Buf; Integer)
            {
                NamespacePrefix = '';
                XmlName = 'Row';
                UseTemporary = true;
                AutoSave = false;
                textelement(Val)
                {

                    trigger OnAfterAssignVariable()
                    begin
                        Error('got %1', Val);
                    end;
                }
            }
        }
    }
}

// local object: its own schema is under test (import with an empty or omitted prefix)
xmlport 69216 "LT XN0 Imp Table Omitted"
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
            NamespacePrefix = 'ns1';
            tableelement(Buf; Integer)
            {
                XmlName = 'Row';
                UseTemporary = true;
                AutoSave = false;
                textelement(Val)
                {

                    trigger OnAfterAssignVariable()
                    begin
                        Error('got %1', Val);
                    end;
                }
            }
        }
    }
}

// local object: its own schema is under test (text element root without the property)
xmlport 69217 "LT XN0 Root Text Omit"
{
    Format = Xml;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';

    schema
    {
        textelement(Root)
        {
            textelement(Prefixed)
            {
                NamespacePrefix = 'ns1';
                trigger OnBeforePassVariable()
                begin
                    Prefixed := 'prefixed';
                end;
            }
            textelement(Omitted)
            {
                trigger OnBeforePassVariable()
                begin
                    Omitted := 'omitted';
                end;
            }
            textelement(Blank)
            {
                NamespacePrefix = '';
                trigger OnBeforePassVariable()
                begin
                    Blank := 'blank';
                end;
            }
        }
    }
}

// local object: its own schema is under test (table element root without the property)
xmlport 69218 "LT XN0 Root Table Omit"
{
    Format = Xml;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';

    schema
    {
        tableelement(Root; Integer)
        {
            SourceTableView = where(Number = const(1));
            fieldelement(FldPrefixed; Root.Number) { NamespacePrefix = 'ns1'; }
            fieldelement(FldOmitted; Root.Number) { }
            fieldelement(FldBlank; Root.Number) { NamespacePrefix = ''; }
        }
    }
}
