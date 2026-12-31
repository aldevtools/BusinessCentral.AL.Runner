// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-namespaceprefix-property
// Scope: in-scope
// Fixtures used: tables LT XN1 Row and LT XN1 Sub and the xmlports below, read by codeunit 69221 "LT XN1 Blank Ns Tests"
// Facts: NamespacePrefix = '' against the omitted property in import, and in export of the same port (aldevtools/BusinessCentral.AL.Runner#12531).
// Text ports without a Direction property (and two with Direction = Both), with root 'ns1' (PB/PO), root '' or omitted (RB/RO); table element and field
// element ports with Direction = Import and without a Direction property; text ports with Direction = Import under DefaultNamespace used (D),
// UseDefaultNamespace alone (G) and a "" entry (E).
// BC versions: 27, 28, 29

// local object: the rows an import writes; their values are under test
table 69237 "LT XN1 Row"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Id; Integer) { }
        field(3; Val; Text[30]) { }
        field(4; Att; Text[30]) { }
        field(5; Note; Text[30]) { }
    }
}

// local object: the rows of the nested table element
table 69238 "LT XN1 Sub"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Val; Text[30]) { }
    }
}

// local object: its own schema is under test (this and every xmlport of this file)
xmlport 69268 "LT XN1 Both PB"
{
    Format = Xml; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) { NamespacePrefix = '';
        trigger OnBeforePassVariable() begin C := 'c'; end;
        trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}

xmlport 69269 "LT XN1 Both PO"
{
    Format = Xml; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) {
        trigger OnBeforePassVariable() begin C := 'c'; end;
        trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}

xmlport 69270 "LT XN1 Both RB"
{
    Format = Xml; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = ''; textelement(C) { NamespacePrefix = '';
        trigger OnBeforePassVariable() begin C := 'c'; end;
        trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}

xmlport 69271 "LT XN1 Both RO"
{
    Format = Xml; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema { textelement(Root) { textelement(C) {
        trigger OnBeforePassVariable() begin C := 'c'; end;
        trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}

xmlport 69272 "LT XN1 Expl PB"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) { NamespacePrefix = '';
        trigger OnBeforePassVariable() begin C := 'c'; end;
        trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}

xmlport 69273 "LT XN1 Expl PO"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(C) {
        trigger OnBeforePassVariable() begin C := 'c'; end;
        trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}

xmlport 69274 "LT XN1 Tab Imp B"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = '';
            tableelement(Row; "LT XN1 Row")
            {
                NamespacePrefix = '';
                fieldattribute(K; Row.Code) { NamespacePrefix = ''; }
                textattribute(A) { NamespacePrefix = ''; trigger OnAfterAssignVariable() begin Row.Att := A; end; }
                fieldelement(Id; Row.Id) { NamespacePrefix = ''; }
                fieldelement(Val; Row.Val) { NamespacePrefix = ''; }
                textelement(Note) { NamespacePrefix = ''; trigger OnAfterAssignVariable() begin Row.Note := Note; end; }
                tableelement(Sub; "LT XN1 Sub")
                {
                    NamespacePrefix = '';
                    fieldattribute(SK; Sub.Code) { NamespacePrefix = ''; }
                    fieldelement(SV; Sub.Val) { NamespacePrefix = ''; }
                }
            }
        }
    }
}

xmlport 69275 "LT XN1 Tab Imp O"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "LT XN1 Row")
            {
                fieldattribute(K; Row.Code) { }
                textattribute(A) { trigger OnAfterAssignVariable() begin Row.Att := A; end; }
                fieldelement(Id; Row.Id) { }
                fieldelement(Val; Row.Val) { }
                textelement(Note) { trigger OnAfterAssignVariable() begin Row.Note := Note; end; }
                tableelement(Sub; "LT XN1 Sub")
                {
                    fieldattribute(SK; Sub.Code) { }
                    fieldelement(SV; Sub.Val) { }
                }
            }
        }
    }
}

xmlport 69276 "LT XN1 Tab Both B"
{
    Format = Xml; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = '';
            tableelement(Row; "LT XN1 Row")
            {
                NamespacePrefix = '';
                fieldattribute(K; Row.Code) { NamespacePrefix = ''; }
                textattribute(A)
                {
                    NamespacePrefix = '';
                    trigger OnBeforePassVariable() begin A := Row.Att; end;
                    trigger OnAfterAssignVariable() begin Row.Att := A; end;
                }
                fieldelement(Id; Row.Id) { NamespacePrefix = ''; }
                fieldelement(Val; Row.Val) { NamespacePrefix = ''; }
                textelement(Note)
                {
                    NamespacePrefix = '';
                    trigger OnBeforePassVariable() begin Note := Row.Note; end;
                    trigger OnAfterAssignVariable() begin Row.Note := Note; end;
                }
                tableelement(Sub; "LT XN1 Sub")
                {
                    NamespacePrefix = '';
                    fieldattribute(SK; Sub.Code) { NamespacePrefix = ''; }
                    fieldelement(SV; Sub.Val) { NamespacePrefix = ''; }
                }
            }
        }
    }
}

xmlport 69277 "LT XN1 Tab Both O"
{
    Format = Xml; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "LT XN1 Row")
            {
                fieldattribute(K; Row.Code) { }
                textattribute(A)
                {
                    trigger OnBeforePassVariable() begin A := Row.Att; end;
                    trigger OnAfterAssignVariable() begin Row.Att := A; end;
                }
                fieldelement(Id; Row.Id) { }
                fieldelement(Val; Row.Val) { }
                textelement(Note)
                {
                    trigger OnBeforePassVariable() begin Note := Row.Note; end;
                    trigger OnAfterAssignVariable() begin Row.Note := Note; end;
                }
                tableelement(Sub; "LT XN1 Sub")
                {
                    fieldattribute(SK; Sub.Code) { }
                    fieldelement(SV; Sub.Val) { }
                }
            }
        }
    }
}

xmlport 69280 "LT XN1 D Imp B"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = ''; textelement(C) { NamespacePrefix = ''; trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}

xmlport 69281 "LT XN1 D Imp O"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    DefaultNamespace = 'urn:lt-xn-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(C) { trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}

xmlport 69282 "LT XN1 G Imp B"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    UseDefaultNamespace = true;
    schema { textelement(Root) { NamespacePrefix = ''; textelement(C) { NamespacePrefix = ''; trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}

xmlport 69283 "LT XN1 G Imp O"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-xn';
    UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(C) { trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}

xmlport 69284 "LT XN1 E Imp B"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema { textelement(Root) { NamespacePrefix = ''; textelement(C) { NamespacePrefix = ''; trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}

xmlport 69285 "LT XN1 E Imp O"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:lt-xn-e', ns1 = 'urn:lt-xn';
    schema { textelement(Root) { textelement(C) { trigger OnAfterAssignVariable() begin Error('got %1', C); end; } } }
}
