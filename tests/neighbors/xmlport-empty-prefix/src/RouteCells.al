// The choice between the namespace rule and the port without it falls before the first object trigger: object trigger x
// document x schema (69400 to 69407: the schema builds; 69410 to 69417: a blank prefix without a "" entry). Each test fails
// with `log|last error`, so that the comparison with main shows both. A port with an object trigger has main's answer.
codeunit 69420 "NB31 Route Log"
{
    SingleInstance = true;

    var
        T: Text;

    procedure Add(V: Text)
    begin
        T += V;
    end;

    procedure Take(): Text
    var
        V: Text;
    begin
        V := T;
        T := '';
        exit(V);
    end;
}
xmlport 69400 "NB31 Rt Builds None"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:1', ns2 = 'urn:1'; DefaultNamespace = 'urn:d'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(A) { NamespacePrefix = 'ns1'; } textelement(B) { } } }
}
xmlport 69401 "NB31 Rt Builds Init Logs"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:1', ns2 = 'urn:1'; DefaultNamespace = 'urn:d'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(A) { NamespacePrefix = 'ns1'; } textelement(B) { } } }
    trigger OnInitXmlPort() begin L.Add('init;'); end;
    var L: Codeunit "NB31 Route Log";
}
xmlport 69402 "NB31 Rt Builds Pre Logs"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:1', ns2 = 'urn:1'; DefaultNamespace = 'urn:d'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(A) { NamespacePrefix = 'ns1'; } textelement(B) { } } }
    trigger OnPreXmlPort() begin L.Add('pre;'); end;
    var L: Codeunit "NB31 Route Log";
}
xmlport 69403 "NB31 Rt Builds Init Raises"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:1', ns2 = 'urn:1'; DefaultNamespace = 'urn:d'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(A) { NamespacePrefix = 'ns1'; } textelement(B) { } } }
    trigger OnInitXmlPort() begin L.Add('init;'); Error('raised'); end;
    var L: Codeunit "NB31 Route Log";
}
xmlport 69404 "NB31 Rt Builds Pre Raises"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:1', ns2 = 'urn:1'; DefaultNamespace = 'urn:d'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(A) { NamespacePrefix = 'ns1'; } textelement(B) { } } }
    trigger OnPreXmlPort() begin L.Add('pre;'); Error('raised'); end;
    var L: Codeunit "NB31 Route Log";
}
xmlport 69405 "NB31 Rt Builds Init Quits"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:1', ns2 = 'urn:1'; DefaultNamespace = 'urn:d'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(A) { NamespacePrefix = 'ns1'; } textelement(B) { } } }
    trigger OnInitXmlPort() begin L.Add('init;'); currXMLport.Quit(); end;
    var L: Codeunit "NB31 Route Log";
}
xmlport 69406 "NB31 Rt Builds Pre Quits"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:1', ns2 = 'urn:1'; DefaultNamespace = 'urn:d'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(A) { NamespacePrefix = 'ns1'; } textelement(B) { } } }
    trigger OnPreXmlPort() begin L.Add('pre;'); currXMLport.Quit(); end;
    var L: Codeunit "NB31 Route Log";
}
xmlport 69407 "NB31 Rt Builds Post Logs"
{
    Format = Xml; Direction = Both; Encoding = UTF8; UseRequestPage = false;
    Namespaces = ns1 = 'urn:1', ns2 = 'urn:1'; DefaultNamespace = 'urn:d'; UseDefaultNamespace = true;
    schema { textelement(Root) { textelement(A) { NamespacePrefix = 'ns1'; } textelement(B) { } } }
    trigger OnPostXmlPort() begin L.Add('post;'); end;
    var L: Codeunit "NB31 Route Log";
}
xmlport 69410 "NB31 Rt Blank None"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false; Namespaces = ns1 = 'urn:1';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; tableelement(R; "LT XN1 Buf") { NamespacePrefix = ''; UseTemporary = true; fieldelement(Id; R.Id) { NamespacePrefix = 'ns1'; } } } }
}
xmlport 69411 "NB31 Rt Blank Init Logs"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false; Namespaces = ns1 = 'urn:1';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; tableelement(R; "LT XN1 Buf") { NamespacePrefix = ''; UseTemporary = true; fieldelement(Id; R.Id) { NamespacePrefix = 'ns1'; } } } }
    trigger OnInitXmlPort() begin L.Add('init;'); end;
    var L: Codeunit "NB31 Route Log";
}
xmlport 69412 "NB31 Rt Blank Pre Logs"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false; Namespaces = ns1 = 'urn:1';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; tableelement(R; "LT XN1 Buf") { NamespacePrefix = ''; UseTemporary = true; fieldelement(Id; R.Id) { NamespacePrefix = 'ns1'; } } } }
    trigger OnPreXmlPort() begin L.Add('pre;'); end;
    var L: Codeunit "NB31 Route Log";
}
xmlport 69413 "NB31 Rt Blank Init Raises"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false; Namespaces = ns1 = 'urn:1';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; tableelement(R; "LT XN1 Buf") { NamespacePrefix = ''; UseTemporary = true; fieldelement(Id; R.Id) { NamespacePrefix = 'ns1'; } } } }
    trigger OnInitXmlPort() begin L.Add('init;'); Error('raised'); end;
    var L: Codeunit "NB31 Route Log";
}
xmlport 69414 "NB31 Rt Blank Pre Raises"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false; Namespaces = ns1 = 'urn:1';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; tableelement(R; "LT XN1 Buf") { NamespacePrefix = ''; UseTemporary = true; fieldelement(Id; R.Id) { NamespacePrefix = 'ns1'; } } } }
    trigger OnPreXmlPort() begin L.Add('pre;'); Error('raised'); end;
    var L: Codeunit "NB31 Route Log";
}
xmlport 69415 "NB31 Rt Blank Init Quits"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false; Namespaces = ns1 = 'urn:1';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; tableelement(R; "LT XN1 Buf") { NamespacePrefix = ''; UseTemporary = true; fieldelement(Id; R.Id) { NamespacePrefix = 'ns1'; } } } }
    trigger OnInitXmlPort() begin L.Add('init;'); currXMLport.Quit(); end;
    var L: Codeunit "NB31 Route Log";
}
xmlport 69416 "NB31 Rt Blank Pre Quits"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false; Namespaces = ns1 = 'urn:1';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; tableelement(R; "LT XN1 Buf") { NamespacePrefix = ''; UseTemporary = true; fieldelement(Id; R.Id) { NamespacePrefix = 'ns1'; } } } }
    trigger OnPreXmlPort() begin L.Add('pre;'); currXMLport.Quit(); end;
    var L: Codeunit "NB31 Route Log";
}
xmlport 69417 "NB31 Rt Blank Post Logs"
{
    Format = Xml; Direction = Import; Encoding = UTF8; UseRequestPage = false; Namespaces = ns1 = 'urn:1';
    schema { textelement(Root) { NamespacePrefix = 'ns1'; tableelement(R; "LT XN1 Buf") { NamespacePrefix = ''; UseTemporary = true; fieldelement(Id; R.Id) { NamespacePrefix = 'ns1'; } } } }
    trigger OnPostXmlPort() begin L.Add('post;'); end;
    var L: Codeunit "NB31 Route Log";
}
codeunit 69421 "NB31 Route Cells"
{
    Subtype = Test;

    local procedure ImportThenOk(Id: Integer; Xml: Text)
    var
        Buf: Record "LT XN1 Buf" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Buf.Body.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Xml);
        Buf.Body.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(Id, InS);
        Error('imported');
    end;

    local procedure Answer(Id: Integer; Xml: Text)
    var
        L: Codeunit "NB31 Route Log";
        E: Text;
    begin
        L.Take();
        asserterror ImportThenOk(Id, Xml);
        E := GetLastErrorText();
        Error('%1|%2', L.Take(), E);
    end;

    local procedure Accepted(Id: Integer)
    begin
        if Id < 69410 then
            Answer(Id, '<Root xmlns="urn:d" xmlns:ns1="urn:1"><ns1:A>a</ns1:A><B>b</B></Root>')
        else
            Answer(Id, '<ns1:Root xmlns:ns1="urn:1"><R><ns1:Id>1</ns1:Id></R></ns1:Root>');
    end;

    local procedure Missing(Id: Integer)
    begin
        if Id < 69410 then
            Answer(Id, '<Root xmlns="urn:d" xmlns:ns1="urn:1"><ns1:A>a</ns1:A></Root>')
        else
            Answer(Id, '<ns1:Root xmlns:ns1="urn:1"/>');
    end;

    local procedure OtherRoot(Id: Integer)
    begin
        Answer(Id, '<Other/>');
    end;

    local procedure Unreadable(Id: Integer)
    begin
        Answer(Id, '<Root');
    end;

    [Test] procedure Builds_None_Accepted() begin Accepted(69400); end;
    [Test] procedure Builds_None_Missing() begin Missing(69400); end;
    [Test] procedure Builds_None_OtherRoot() begin OtherRoot(69400); end;
    [Test] procedure Builds_None_Unreadable() begin Unreadable(69400); end;
    [Test] procedure Builds_InitLogs_Accepted() begin Accepted(69401); end;
    [Test] procedure Builds_InitLogs_Missing() begin Missing(69401); end;
    [Test] procedure Builds_InitLogs_OtherRoot() begin OtherRoot(69401); end;
    [Test] procedure Builds_InitLogs_Unreadable() begin Unreadable(69401); end;
    [Test] procedure Builds_PreLogs_Accepted() begin Accepted(69402); end;
    [Test] procedure Builds_PreLogs_Missing() begin Missing(69402); end;
    [Test] procedure Builds_PreLogs_OtherRoot() begin OtherRoot(69402); end;
    [Test] procedure Builds_PreLogs_Unreadable() begin Unreadable(69402); end;
    [Test] procedure Builds_InitRaises_Accepted() begin Accepted(69403); end;
    [Test] procedure Builds_InitRaises_OtherRoot() begin OtherRoot(69403); end;
    [Test] procedure Builds_PreRaises_Accepted() begin Accepted(69404); end;
    [Test] procedure Builds_PreRaises_OtherRoot() begin OtherRoot(69404); end;
    [Test] procedure Builds_InitQuits_Accepted() begin Accepted(69405); end;
    [Test] procedure Builds_InitQuits_OtherRoot() begin OtherRoot(69405); end;
    [Test] procedure Builds_PreQuits_Accepted() begin Accepted(69406); end;
    [Test] procedure Builds_PreQuits_OtherRoot() begin OtherRoot(69406); end;
    [Test] procedure Builds_PostLogs_Accepted() begin Accepted(69407); end;
    [Test] procedure Builds_PostLogs_OtherRoot() begin OtherRoot(69407); end;
    [Test] procedure Blank_None_Accepted() begin Accepted(69410); end;
    [Test] procedure Blank_None_Missing() begin Missing(69410); end;
    [Test] procedure Blank_None_OtherRoot() begin OtherRoot(69410); end;
    [Test] procedure Blank_None_Unreadable() begin Unreadable(69410); end;
    [Test] procedure Blank_InitLogs_Accepted() begin Accepted(69411); end;
    [Test] procedure Blank_InitLogs_OtherRoot() begin OtherRoot(69411); end;
    [Test] procedure Blank_PreLogs_Accepted() begin Accepted(69412); end;
    [Test] procedure Blank_PreLogs_OtherRoot() begin OtherRoot(69412); end;
    [Test] procedure Blank_InitRaises_Accepted() begin Accepted(69413); end;
    [Test] procedure Blank_InitRaises_OtherRoot() begin OtherRoot(69413); end;
    [Test] procedure Blank_PreRaises_Accepted() begin Accepted(69414); end;
    [Test] procedure Blank_PreRaises_OtherRoot() begin OtherRoot(69414); end;
    [Test] procedure Blank_InitQuits_Accepted() begin Accepted(69415); end;
    [Test] procedure Blank_InitQuits_OtherRoot() begin OtherRoot(69415); end;
    [Test] procedure Blank_PreQuits_Accepted() begin Accepted(69416); end;
    [Test] procedure Blank_PreQuits_OtherRoot() begin OtherRoot(69416); end;
    [Test] procedure Blank_PostLogs_Accepted() begin Accepted(69417); end;
    [Test] procedure Blank_PostLogs_OtherRoot() begin OtherRoot(69417); end;
}
