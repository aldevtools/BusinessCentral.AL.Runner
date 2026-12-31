// Documents that do not have the port's shape: the two cases of review round 4, a `""` entry after a named one, repeats,
// missing and reordered elements. A document the namespace rule does not decide has main's answer.
xmlport 69310 "NB31 W Shared Uri Default"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-wk', ns2 = 'urn:lt-wk'; DefaultNamespace = 'urn:lt-wk-d'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(A) { NamespacePrefix = 'ns1'; } textelement(B) { } } }
}
xmlport 69311 "NB31 W Blank Table"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-wk';
    schema
    {
        textelement(Root)
        {
            NamespacePrefix = 'ns1';
            tableelement(R; "LT XN1 Buf")
            {
                NamespacePrefix = '';
                fieldelement(RId; R.Id) { NamespacePrefix = 'ns1'; }
            }
        }
    }
}
xmlport 69312 "NB31 W Text Children"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = "" = 'urn:e';
    schema
    {
        textelement(Root)
        {
            textelement(W) { NamespacePrefix = ''; textelement(WId) { NamespacePrefix = ''; } textelement(WA) { } }
            textelement(Tail) { }
        }
    }
}
xmlport 69313 "NB31 W Late Entry"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:lt-wk', "" = 'urn:lt-wk-e';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; textelement(E) { NamespacePrefix = 'ns1'; } } }
}

codeunit 69266 "NB31 Walk Cells"
{
    Subtype = Test;

    [Test]
    procedure SharedUriFull()
    begin
        Import(69310, '<Root xmlns="urn:lt-wk-d" xmlns:ns1="urn:lt-wk"><ns1:A>a</ns1:A><B>b</B></Root>');
    end;

    [Test]
    procedure SharedUriMissing()
    begin
        Import(69310, '<Root xmlns="urn:lt-wk-d"><B>b</B></Root>');
    end;

    [Test]
    procedure SharedUriOtherRoot()
    begin
        Import(69310, '<Other xmlns="urn:lt-wk-d"/>');
    end;

    [Test]
    procedure BlankTableTwoRows()
    begin
        Rows('<ns1:Root xmlns:ns1="urn:lt-wk"><R><ns1:RId>1</ns1:RId></R><R><ns1:RId>2</ns1:RId></R></ns1:Root>');
    end;

    [Test]
    procedure BlankTableNoRow()
    begin
        Rows('<ns1:Root xmlns:ns1="urn:lt-wk"/>');
    end;

    [Test]
    procedure BlankTableMissingField()
    begin
        Rows('<ns1:Root xmlns:ns1="urn:lt-wk"><R/></ns1:Root>');
    end;

    [Test]
    procedure BlankTableOtherRoot()
    begin
        Rows('<Other/>');
    end;

    [Test]
    procedure TextChildrenFull()
    begin
        Import(69312, '<Root xmlns="urn:e"><W><WId>1</WId><WA>a</WA></W><Tail>t</Tail></Root>');
    end;

    [Test]
    procedure TextWithChildrenTwice()
    begin
        Import(69312, '<Root xmlns="urn:e"><W><WId>1</WId><WA>a</WA></W><W><WId>2</WId><WA>b</WA></W><Tail>t</Tail></Root>');
    end;

    [Test]
    procedure TextLeafTwice()
    begin
        Import(69312, '<Root xmlns="urn:e"><W><WId>1</WId><WA>a</WA></W><Tail>t</Tail><Tail>u</Tail></Root>');
    end;

    [Test]
    procedure TextMissing()
    begin
        Import(69312, '<Root xmlns="urn:e"><W><WId>1</WId><WA>a</WA></W></Root>');
    end;

    [Test]
    procedure TextReordered()
    begin
        Import(69312, '<Root xmlns="urn:e"><Tail>t</Tail><W><WId>1</WId><WA>a</WA></W></Root>');
    end;

    [Test]
    procedure LateEntryNamed()
    begin
        Import(69313, '<ns1:Root xmlns:ns1="urn:lt-wk"><ns1:E>e</ns1:E></ns1:Root>');
    end;

    [Test]
    procedure LateEntryBare()
    begin
        Import(69313, '<Root><E>e</E></Root>');
    end;

    local procedure Import(Id: Integer; Document: Text)
    var
        Holder: Record "LT XN1 Buf" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Holder.Body.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Document);
        Holder.Body.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(Id, InS);
    end;

    local procedure Rows(Document: Text)
    var
        Buf: Record "LT XN1 Buf";
    begin
        Import(69311, Document);
        Error('rows: %1', Buf.Count());
    end;
}
