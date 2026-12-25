// XmlAttributeCollection.Get(Name) next to the shapes the corpus pins. Every expected value is one that the corpus or its pull
// request 2766 measures on BC, but the Refused_ tests: BC stops there, and they expect what the runner answered before.
table 50100 "NB AG Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Get(E: XmlElement; Name: Text): Text
    var
        A: XmlAttribute;
    begin
        if E.Attributes().Get(Name, A) then
            exit('Yes ' + A.Value());
        exit('No ');
    end;
}

codeunit 50101 "NB AG Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB AG Tests", 'OnGet', '', false, false)]
    local procedure GetOnGet(E: XmlElement; var Result: Text)
    var
        A: XmlAttribute;
    begin
        if E.Attributes().Get('a', A) then
            Result := 'Yes ' + A.Value();
    end;
}

codeunit 50100 "NB AG Tests"
{
    Subtype = Test;

    [IntegrationEvent(false, false)]
    local procedure OnGet(E: XmlElement; var Result: Text)
    begin
    end;

    [TryFunction]
    local procedure TryGet(E: XmlElement)
    var
        A: XmlAttribute;
    begin
        E.Attributes().Get('a', A);
    end;

    local procedure Get(E: XmlElement; Name: Text): Text
    var
        A: XmlAttribute;
    begin
        if E.Attributes().Get(Name, A) then
            exit('Yes ' + A.Value());
        exit('No ');
    end;

    local procedure Load(Source: Text; var E: XmlElement)
    var
        D: XmlDocument;
    begin
        XmlDocument.ReadFrom(Source, D);
        D.GetRoot(E);
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure Created_Used()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.Create('a', 'urn:p', 'ns'));
        AreEqual('No ', Get(E, 'a'));
    end;

    [Test]
    procedure Created_First()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.Create('a', 'urn:p', 'ns'));
        E.SetAttribute('a', 'plain');
        AreEqual('Yes plain', Get(E, 'a'));
    end;

    [Test]
    procedure CollectionSet_First()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.Attributes().Set('a', 'urn:p', 'ns');
        E.SetAttribute('a', 'plain');
        AreEqual('Yes plain', Get(E, 'a'));
    end;

    [Test]
    procedure Created_Statement()
    var
        E: XmlElement;
        A: XmlAttribute;
    begin
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.Create('a', 'urn:p', 'ns'));
        asserterror E.Attributes().Get('a', A);
        AreEqual('XmlNodeNotFound', GetLastErrorCode());
    end;

    [Test]
    procedure Copy_First()
    var
        E: XmlElement;
        Q: XmlElement;
        N: XmlNode;
    begin
        E := XmlElement.Create('r');
        E.SetAttribute('a', 'urn:p', 'ns');
        E.SetAttribute('a', 'plain');
        Q := XmlElement.Create('q');
        Q.Add(E);
        Q.Add(E);
        Q.GetChildElements().Get(2, N);
        E := N.AsXmlElement();
        AreEqual('Yes plain', Get(E, 'a'));
    end;

    [Test]
    procedure XmlLang_Created()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.Create('lang', 'http://www.w3.org/XML/1998/namespace', 'en'));
        AreEqual('No ', Get(E, 'lang'));
    end;

    [Test]
    procedure Expanded()
    var
        E: XmlElement;
    begin
        Load('<r xmlns:p="urn:p" p:a="ns" a="plain"/>', E);
        AreEqual('Yes ns', Get(E, '{urn:p}a'));
    end;

    [Test]
    procedure Expanded_XmlLang()
    var
        E: XmlElement;
    begin
        Load('<r xml:lang="en" lang="plain"/>', E);
        AreEqual('Yes en', Get(E, '{http://www.w3.org/XML/1998/namespace}lang'));
    end;

    [Test]
    procedure Expanded_Declaration()
    var
        E: XmlElement;
    begin
        Load('<r xmlns:p="urn:p" p="plain"/>', E);
        AreEqual('Yes urn:p', Get(E, '{http://www.w3.org/2000/xmlns/}p'));
    end;

    [Test]
    procedure Expanded_DefaultDeclaration()
    var
        E: XmlElement;
    begin
        Load('<r xmlns="urn:d"/>', E);
        AreEqual('No ', Get(E, '{http://www.w3.org/2000/xmlns/}xmlns'));
    end;

    [Test]
    procedure XmlLang_CollectionSet()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.Attributes().Set('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        AreEqual('No ', Get(E, 'lang'));
    end;

    [Test]
    procedure XmlLang_SetAttribute()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.SetAttribute('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        AreEqual('No ', Get(E, 'lang'));
    end;

    [Test]
    procedure Declaration_CreatedInXmlns()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.Create('p', 'http://www.w3.org/2000/xmlns/', 'urn:p'));
        AreEqual('No ', Get(E, 'p'));
    end;

    [Test]
    procedure Declaration_CollectionSet()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.Attributes().Set('p', 'http://www.w3.org/2000/xmlns/', 'urn:p');
        AreEqual('No ', Get(E, 'p'));
    end;

    [Test]
    procedure Declaration_SetAttribute()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.SetAttribute('p', 'http://www.w3.org/2000/xmlns/', 'urn:p');
        AreEqual('No ', Get(E, 'p'));
    end;

    [Test]
    procedure Xmlns_Created()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        asserterror E.Add(XmlAttribute.Create('xmlns', 'http://www.w3.org/2000/xmlns/', 'urn:d'));
        AreEqual('Argument', GetLastErrorCode());
    end;

    [Test]
    procedure Xmlns_SetAttribute()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        asserterror E.SetAttribute('xmlns', 'http://www.w3.org/2000/xmlns/', 'urn:d');
        AreEqual('Argument', GetLastErrorCode());
    end;

    [Test]
    procedure ByNamespace_DefaultDeclarationEmpty()
    var
        E: XmlElement;
        A: XmlAttribute;
        Result: Text;
    begin
        Load('<r xmlns="urn:d"/>', E);
        if E.Attributes().Get('xmlns', '', A) then
            Result := A.Value();
        AreEqual('urn:d', Result);
    end;

    [Test]
    procedure ByNamespace_DefaultDeclarationXmlns()
    var
        E: XmlElement;
        A: XmlAttribute;
        Result: Text;
    begin
        Load('<r xmlns="urn:d"/>', E);
        if E.Attributes().Get('xmlns', 'http://www.w3.org/2000/xmlns/', A) then
            Result := A.Value();
        AreEqual('', Result);
    end;

    [Test]
    procedure Caller_TableProcedure()
    var
        Rec: Record "NB AG Row";
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.Create('a', 'urn:p', 'ns'));
        E.SetAttribute('a', 'plain');
        AreEqual('Yes plain', Rec.Get(E, 'a'));
    end;

    [Test]
    procedure Caller_Subscriber()
    var
        E: XmlElement;
        Result: Text;
    begin
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.Create('a', 'urn:p', 'ns'));
        E.SetAttribute('a', 'plain');
        OnGet(E, Result);
        AreEqual('Yes plain', Result);
    end;

    [Test]
    procedure Caller_TryFunction()
    var
        E: XmlElement;
        Result: Text;
    begin
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.Create('a', 'urn:p', 'ns'));
        if not TryGet(E) then
            Result := GetLastErrorCode();
        AreEqual('XmlNodeNotFound', Result);
    end;

    [Test]
    procedure Name_Code()
    var
        E: XmlElement;
        C: Code[20];
    begin
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.Create('A', 'urn:p', 'ns'));
        E.SetAttribute('A', 'plain');
        C := 'a';
        AreEqual('Yes plain', Get(E, C));
    end;

    [Test]
    procedure Collection_Variable()
    var
        E: XmlElement;
        A: XmlAttribute;
        Coll: XmlAttributeCollection;
        Result: Text;
    begin
        E := XmlElement.Create('r');
        Coll := E.Attributes();
        E.Add(XmlAttribute.Create('a', 'urn:p', 'ns'));
        E.SetAttribute('a', 'plain');
        if Coll.Get('a', A) then
            Result := A.Value();
        AreEqual('plain', Result);
    end;

    [Test]
    procedure Unchanged_Parsed()
    var
        E: XmlElement;
    begin
        Load('<r xmlns:p="urn:p" p:a="ns" a="plain"/>', E);
        AreEqual('Yes plain', Get(E, 'a'));
    end;

    [Test]
    procedure Unchanged_ParsedStatement()
    var
        E: XmlElement;
        A: XmlAttribute;
    begin
        Load('<r xmlns:p="urn:p" p:a="ns"/>', E);
        asserterror E.Attributes().Get('a', A);
        AreEqual('XmlNodeNotFound', GetLastErrorCode());
    end;

    [Test]
    procedure Unchanged_SetAttribute_Used()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.SetAttribute('a', 'urn:p', 'ns');
        AreEqual('No ', Get(E, 'a'));
    end;

    [Test]
    procedure SetAttribute_First()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.SetAttribute('a', 'urn:p', 'ns');
        E.SetAttribute('a', 'plain');
        AreEqual('Yes plain', Get(E, 'a'));
    end;

    [Test]
    procedure Unchanged_Xmlns()
    var
        E: XmlElement;
    begin
        Load('<r xmlns="urn:d"/>', E);
        AreEqual('Yes urn:d', Get(E, 'xmlns'));
    end;

    [Test]
    procedure Unchanged_DefaultDeclarationSet()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r', 'urn:d');
        E.SetAttribute('xmlns', 'urn:d');
        AreEqual('Yes urn:d', Get(E, 'xmlns'));
    end;

    [Test]
    procedure Unchanged_CombiningMark()
    var
        E: XmlElement;
    begin
        Load('<r a="1"/>', E);
        AreEqual('No ', Get(E, 'é'));
    end;

    [Test]
    procedure Unchanged_DeclarationByXmlns()
    var
        E: XmlElement;
        A: XmlAttribute;
        Result: Text;
    begin
        Load('<r xmlns:p="urn:p"/>', E);
        if E.Attributes().Get('p', 'http://www.w3.org/2000/xmlns/', A) then
            Result := A.Value();
        AreEqual('urn:p', Result);
    end;

    [Test]
    procedure Unchanged_NamespaceUri()
    var
        E: XmlElement;
        A: XmlAttribute;
    begin
        Load('<r xmlns="urn:d"/>', E);
        E.Attributes().Get('xmlns', A);
        AreEqual('', A.NamespaceUri());
    end;

    [Test]
    procedure Unchanged_ByNamespace()
    var
        E: XmlElement;
        A: XmlAttribute;
        Result: Text;
    begin
        E := XmlElement.Create('r');
        E.SetAttribute('a', 'plain');
        E.Add(XmlAttribute.Create('a', 'urn:p', 'ns'));
        if E.Attributes().Get('a', 'urn:p', A) then
            Result := A.Value();
        AreEqual('ns', Result);
    end;

    [Test]
    procedure Unchanged_ByEmptyNamespace()
    var
        E: XmlElement;
        A: XmlAttribute;
        Result: Text;
    begin
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.Create('a', 'urn:p', 'ns'));
        E.SetAttribute('a', 'plain');
        if E.Attributes().Get('a', '', A) then
            Result := A.Value();
        AreEqual('plain', Result);
    end;

    [Test]
    procedure Unchanged_ByIndex()
    var
        E: XmlElement;
        A: XmlAttribute;
        Result: Text;
    begin
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.Create('a', 'urn:p', 'ns'));
        E.SetAttribute('a', 'plain');
        if E.Attributes().Get(1, A) then
            Result := A.Value();
        AreEqual('ns', Result);
    end;

    [Test]
    procedure Unchanged_Set()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.Create('a', 'urn:p', 'ns'));
        E.Attributes().Set('a', 'plain');
        AreEqual('2', Format(E.Attributes().Count()));
    end;

    [Test]
    procedure Unchanged_Remove()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.Create('a', 'urn:p', 'ns'));
        E.SetAttribute('a', 'plain');
        E.Attributes().Remove('a');
        AreEqual('1', Format(E.Attributes().Count()));
    end;

    [Test]
    procedure SetAttribute_Statement()
    var
        E: XmlElement;
        A: XmlAttribute;
    begin
        E := XmlElement.Create('r');
        E.SetAttribute('a', 'urn:p', 'ns');
        asserterror E.Attributes().Get('a', A);
        AreEqual('XmlNodeNotFound', GetLastErrorCode());
    end;

    [Test]
    procedure Refused_PrefixedName()
    var
        E: XmlElement;
    begin
        Load('<r xmlns:p="urn:p" p:a="ns" a="plain"/>', E);
        AreEqual('Yes ns', Get(E, 'p:a'));
    end;

    [Test]
    procedure Refused_EmptyName()
    var
        E: XmlElement;
    begin
        Load('<r xmlns:p="urn:p" p:a="ns" a="plain"/>', E);
        AreEqual('No ', Get(E, ''));
    end;

    [Test]
    procedure Refused_NameWithSpace()
    var
        E: XmlElement;
    begin
        Load('<r xmlns:p="urn:p" p:a="ns" a="plain"/>', E);
        AreEqual('No ', Get(E, 'a b'));
    end;

    [Test]
    procedure Refused_Superscript()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        AreEqual('No ', Get(E, 'a²'));
    end;

    [Test]
    procedure Refused_SetXmlns()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r');
        E.Attributes().Set('xmlns', 'http://www.w3.org/2000/xmlns/', 'urn:d');
        AreEqual('1', Format(E.Attributes().Count()));
    end;
}
