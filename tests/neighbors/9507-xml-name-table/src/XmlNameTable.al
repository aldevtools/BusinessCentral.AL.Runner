// Neighbors of the XmlNameTable, Format and NamespacePrefix cells of issue 9507. XNT Kept: shapes no test measures
// that keep main's answer. XNT Served: the pinned shapes. XNT Refused: shapes no test measures that main and the head refuse.

codeunit 50100 "XNT Kept"
{
    Subtype = Test;

    [Test]
    procedure Format_DocumentType_KeepsMain()
    // keeps main's answer
    var
        Dt: XmlDocumentType;
        Got: Text;
    begin
        Dt := XmlDocumentType.Create('a', '', '', '');
        Got := Format(Dt);
        if Got <> '<!DOCTYPE a PUBLIC "" ""[]>' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Name_ClearedElement_KeepsMain()
    // keeps main's answer
    var
        E: XmlElement;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        Clear(E);
        asserterror Got := E.Name();
        Got := GetLastErrorCode();
        if Got <> 'NotInitialized' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Add_ClearedDocument_KeepsMain()
    // keeps main's answer
    var
        Doc: XmlDocument;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Clear(Doc);
        Doc.Add(XmlElement.Create('b'));
        Doc.WriteTo(Txt);
        Got := Format(Txt.EndsWith('<b />'));
        if Got <> 'Yes' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Name_AttachedUndeclaredInTree_KeepsMain()
    // keeps main's answer
    var
        E: XmlElement;
        A: XmlAttribute;
        P: XmlElement;
        N: XmlNode;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E := XmlElement.Create('e');
        P := XmlElement.Create('p');
        P.Add(E);
        P.GetChildElements().Get(1, N);
        N.AsXmlElement().Add(A);
        Got := A.Name();
        if Got <> ':k' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure IsXmlText_AfterMissedListGet_KeepsMain()
    // keeps main's answer
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Doc.SelectNodes('/b', L);
        if L.Get(1, N) then;
        Got := Format(N.IsXmlText());
        if Got <> 'No' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure GetParent_AfterRaisingSelect_KeepsMain()
    // keeps main's answer
    var
        Doc: XmlDocument;
        E: XmlElement;
        N: XmlNode;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        asserterror Doc.SelectSingleNode('/b', N);
        asserterror Got := Format(N.GetParent(E));
        Got := GetLastErrorCode();
        if Got <> 'NotInitialized' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueRead_KeepsMain()
    // keeps main's answer
    var
        Doc: XmlDocument;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xml:space="v"/>', Doc);
        Doc.WriteTo(Txt);
        Got := Format(Txt.Contains('xml:space="v"'));
        if Got <> 'Yes' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Manager_WithoutTable_KeepsMain()
    // keeps main's answer
    var
        Mgr: XmlNamespaceManager;
        Txt: Text;
        Got: Text;
    begin
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.PushScope();
        Got := Format(Mgr.HasNamespace('p')) + '|' + Format(Mgr.LookupPrefix('urn:p', Txt)) + '|' + Txt;
        if Got <> 'No|Yes|p' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_ManagerWithoutALoss()
    // It lost nothing, so its own declarations are read.
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        Mgr.AddNamespace('p', 'urn:p');
        L.Add(Mgr);
        Got := Format(L.Get(1).LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'Yes|urn:p' then
            Error('got [%1]', Got);
    end;
}

codeunit 50101 "XNT Served"
{
    Subtype = Test;

    [Test]
    procedure VariableTable_AddThenGet()
    var
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        Got := Format(NT.Get('abc', Txt)) + '|' + Txt;
        if Got <> 'Yes|abc' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure VariableTable_GetFromNeverUsed()
    var
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        Got := Format(NT.Get('abc', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_GetForeignName()
    var
        Doc: XmlDocument;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Got := Format(Doc.NameTable().Get('urn:q-y29', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure ManagerTable_SharedWithVariable()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        NT := Doc.NameTable();
        Mgr.NameTable := NT;
        Mgr.AddNamespace('p', 'urn:p');
        Got := Format(NT.Get('p', Txt)) + '|' + Txt;
        if Got <> 'Yes|p' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure ManagerTable_ReadBack()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.NameTable(Doc.NameTable());
        Mgr.AddNamespace('p', 'urn:p');
        NT := Mgr.NameTable();
        Got := Format(NT.Get('urn:p', Txt)) + '|' + Txt;
        if Got <> 'Yes|urn:p' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManagerWithNamespace_Lookup()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Mgr.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure VariableTable_IntoManagerWithNamespace_Lookup()
    var
        NT: XmlNameTable;
        Mgr: XmlNamespaceManager;
        Txt: Text;
        Got: Text;
    begin
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(NT);
        Got := Format(Mgr.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManagerWithScope_Lookup()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.PushScope();
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Mgr.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManagerWithTable_Lookup()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.NameTable(Doc.NameTable());
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Mgr.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure ManagersTable_IntoManagerWithNamespace_Lookup()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        MgrB: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        NT := Doc.NameTable();
        Mgr.NameTable(NT);
        MgrB.AddNamespace('p', 'urn:p');
        MgrB.NameTable(NT);
        Got := Format(MgrB.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Format_ReadDocument()
    var
        Doc: XmlDocument;
        Got: Text;
        CrLf: Text[2];
    begin
        CrLf[1] := 13;
        CrLf[2] := 10;
        XmlDocument.ReadFrom('<a/>', Doc);
        Got := Format(Doc);
        if Got <> '<?xml version="1.0" encoding="utf-16"?>' + CrLf + '<a />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Format_RootElement()
    var
        Doc: XmlDocument;
        E: XmlElement;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Doc.GetRoot(E);
        Got := Format(E);
        if Got <> '<a />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Format_CreatedAttribute()
    var
        Got: Text;
    begin
        Got := Format(XmlAttribute.Create('k', 'v'));
        if Got <> 'k="v"' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Format_CreatedText()
    var
        Got: Text;
    begin
        Got := Format(XmlText.Create('t'));
        if Got <> 't' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Format_UnassignedDocument()
    var
        Doc: XmlDocument;
        Got: Text;
    begin
        asserterror Got := Format(Doc);
        Got := GetLastErrorCode();
        if Got <> 'InvalidOperation' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Format_UnassignedElement()
    var
        E: XmlElement;
        Got: Text;
    begin
        asserterror Got := Format(E);
        Got := GetLastErrorCode();
        if Got <> 'NotInitialized' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Format_UnassignedNode()
    var
        N: XmlNode;
        Got: Text;
    begin
        asserterror Got := Format(N);
        Got := GetLastErrorCode();
        if Got <> 'NotInitialized' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Prefix_AttachedUndeclared()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E := XmlElement.Create('e');
        E.Add(A);
        Got := '[' + A.NamespacePrefix() + ']';
        if Got <> '[]' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Prefix_AttachedDeclared()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.CreateNamespaceDeclaration('n', 'urn:x'));
        E.Add(A);
        Got := A.Name() + '|' + A.NamespacePrefix();
        if Got <> 'n:k|n' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure VariableTable_Cleared()
    var
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        Clear(NT);
        Got := Format(NT.Get('abc', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure VariableTable_GetOtherNameAfterAdd()
    var
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        Got := Format(NT.Get('xyz', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure VariableTable_GetEmptyName()
    var
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        Got := Format(NT.Get('', Txt)) + '|' + Txt;
        if Got <> 'Yes|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure VariableTable_GetMissingIntoFilledText()
    var
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        Txt := 'before';
        Got := Format(NT.Get('abc', Txt)) + '|' + Txt;
        if Got <> 'No|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure VariableTable_GetResultUnused()
    var
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        NT.Get('abc', Txt);
        Got := Txt;
        if Got <> 'abc' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure VariableTable_GivenToManager()
    var
        NT: XmlNameTable;
        Mgr: XmlNamespaceManager;
        Txt: Text;
        Got: Text;
    begin
        Mgr.NameTable(NT);
        Mgr.AddNamespace('p', 'urn:p');
        Got := Format(NT.Get('p', Txt)) + '|' + Txt;
        if Got <> 'Yes|p' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_Add()
    var
        Doc: XmlDocument;
        NT: XmlNameTable;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        NT := Doc.NameTable();
        Got := NT.Add('x');
        if Got <> 'x' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_GetNameOfDocument()
    var
        Doc: XmlDocument;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Got := Format(Doc.NameTable().Get('a', Txt)) + '|' + Txt;
        if Got <> 'Yes|a' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_GetReservedPrefix()
    var
        Doc: XmlDocument;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Got := Format(Doc.NameTable().Get('xmlns', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure ManagerTable_GetMissing()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        NT := Doc.NameTable();
        Mgr.NameTable(NT);
        Got := Format(NT.Get('urn:x', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure ManagerTable_AfterPushScope()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        NT := Doc.NameTable();
        Mgr.NameTable(NT);
        Mgr.PushScope();
        Mgr.AddNamespace('p', 'urn:p');
        Got := Format(NT.Get('p', Txt)) + '|' + Txt;
        if Got <> 'Yes|p' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure ManagerTable_AfterRemoveNamespace()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        NT := Doc.NameTable();
        Mgr.NameTable(NT);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.RemoveNamespace('p', 'urn:p');
        Got := Format(NT.Get('p', Txt)) + '|' + Txt;
        if Got <> 'Yes|p' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure ManagerWithoutTable_ReadBack()
    var
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        Mgr.AddNamespace('p', 'urn:p');
        NT := Mgr.NameTable();
        Got := Format(NT.Get('p', Txt)) + '|' + Txt;
        if Got <> 'Yes|p' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Prefix_DeclaredAfterTheAttribute()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E := XmlElement.Create('e');
        E.Add(A);
        E.Add(XmlAttribute.CreateNamespaceDeclaration('n', 'urn:x'));
        Got := A.NamespacePrefix();
        if Got <> 'n' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Prefix_DeclaredTwice()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.CreateNamespaceDeclaration('n', 'urn:x'));
        E.Add(XmlAttribute.CreateNamespaceDeclaration('m', 'urn:x'));
        E.Add(A);
        Got := A.NamespacePrefix();
        if Got <> 'n' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Prefix_OtherNamespaceDeclared()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.CreateNamespaceDeclaration('m', 'urn:y'));
        E.Add(A);
        Got := A.NamespacePrefix();
        if Got <> '' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManager_HasNamespace()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Mgr.HasNamespace('p'));
        if Got <> 'No' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManager_LookupPrefix()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Mgr.LookupPrefix('urn:p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManagerWithTwo_HasNamespace()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.AddNamespace('', 'urn:d');
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Mgr.HasNamespace('p')) + Format(Mgr.HasNamespace(''));
        if Got <> 'NoNo' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManagerWithTwo_LookupPrefix()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.AddNamespace('', 'urn:d');
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Mgr.LookupPrefix('urn:d', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManager_DefaultNamespace()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.AddNamespace('', 'urn:d');
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Mgr.LookupNamespace('', Txt)) + '|' + Txt;
        if Got <> 'Yes|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManager_PopScope()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.PushScope();
        Mgr.NameTable(Doc.NameTable());
        Mgr.PopScope();
        Got := Format(Mgr.HasNamespace('p'));
        if Got <> 'No' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManager_DeclaredAgain()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Mgr.AddNamespace('p', 'urn:p');
        Got := Format(Mgr.HasNamespace('p'));
        if Got <> 'Yes' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure OwnTable_IntoManager_HasNamespace()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Mgr.NameTable());
        Got := Format(Mgr.HasNamespace('p'));
        if Got <> 'No' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlNamespace_Detached()
    var
        A: XmlAttribute;
        Got: Text;
    begin
        A := XmlAttribute.Create('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        Got := A.Name() + '|' + A.NamespacePrefix();
        if Got <> 'xml:lang|xml' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlNamespace_Attached()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        A := XmlAttribute.Create('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        E.Add(A);
        Got := A.Name() + '|' + A.NamespacePrefix();
        if Got <> 'xml:lang|xml' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlNamespace_AttachedOtherDeclared()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.CreateNamespaceDeclaration('n', 'urn:x'));
        A := XmlAttribute.Create('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        E.Add(A);
        Got := A.Name() + '|' + A.NamespacePrefix();
        if Got <> 'xml:lang|xml' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlNamespace_Written()
    var
        E: XmlElement;
        A: XmlAttribute;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        A := XmlAttribute.Create('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        E.Add(A);
        E.WriteTo(Txt);
        Got := Txt;
        if Got <> '<e xml:lang="en" />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlNamespace_SetAttribute()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.SetAttribute('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        E.WriteTo(Txt);
        Got := Txt;
        if Got <> '<e xml:lang="en" />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlNamespace_DeclaredAsXml()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.CreateNamespaceDeclaration('xml', 'http://www.w3.org/XML/1998/namespace'));
        E.WriteTo(Txt);
        Got := Txt;
        if Got <> '<e xmlns:xml="http://www.w3.org/XML/1998/namespace" />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlNamespace_DeclaredAsOther()
    var
        A: XmlAttribute;
        Got: Text;
    begin
        asserterror A := XmlAttribute.CreateNamespaceDeclaration('n', 'http://www.w3.org/XML/1998/namespace');
        Got := GetLastErrorCode();
        if Got <> 'Argument' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueWritten()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v'));
        asserterror E.WriteTo(Txt);
        Got := GetLastErrorCode();
        if Got <> 'Argument' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_Attached()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        A := XmlAttribute.Create('n', 'http://www.w3.org/2000/xmlns/', 'urn:x');
        E.Add(A);
        Got := A.Name() + '|' + A.NamespacePrefix();
        if Got <> 'xmlns:n|xmlns' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure VariableTable_GetAnotherMissingName()
    var
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        Got := Format(NT.Get('A', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_GetAnotherMissingName()
    var
        Doc: XmlDocument;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Got := Format(Doc.NameTable().Get('version', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManager_SelectNodes()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        L: XmlNodeList;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Doc.SelectNodes('//p:b', Mgr, L)) + '|' + Format(L.Count());
        if Got <> 'No|0' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManager_SelectSingleNode()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        N: XmlNode;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Doc.SelectSingleNode('//p:b', Mgr, N));
        if Got <> 'No' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManager_DeclaredAgain_Lookup()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Mgr.AddNamespace('q', 'urn:p');
        Got := Format(Mgr.LookupNamespace('q', Txt)) + '|' + Txt;
        if Got <> 'Yes|urn:p' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManager_DeclaredAgain_SelectNodes()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        L: XmlNodeList;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Mgr.AddNamespace('q', 'urn:p');
        Got := Format(Doc.SelectNodes('//q:b', Mgr, L)) + '|' + Format(L.Count());
        if Got <> 'Yes|1' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure VariableTable_GetEmptyNameAfterAdd()
    var
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('');
        Got := Format(NT.Get('', Txt)) + '|' + Txt;
        if Got <> 'Yes|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManagerWithDefaultNamespace_Lookup()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.AddNamespace('', 'urn:d');
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Mgr.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_IntoManagerTwice_Lookup()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Mgr.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueInDocument()
    var
        Doc: XmlDocument;
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v'));
        Doc := XmlDocument.Create();
        Doc.Add(E);
        Txt := 'before';
        asserterror Doc.WriteTo(Txt);
        Got := GetLastErrorCode() + '|' + Txt;
        if Got <> 'Argument|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueNested()
    var
        E: XmlElement;
        P: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v'));
        P := XmlElement.Create('p');
        P.Add(E);
        Txt := 'before';
        asserterror P.WriteTo(Txt);
        Got := GetLastErrorCode() + '|' + Txt;
        if Got <> 'Argument|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueWithOptions()
    var
        E: XmlElement;
        Opt: XmlWriteOptions;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v'));
        Opt.PreserveWhitespace(true);
        Txt := 'before';
        asserterror E.WriteTo(Opt, Txt);
        Got := GetLastErrorCode() + '|' + Txt;
        if Got <> 'Argument|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueWithChild()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v'));
        E.Add(XmlElement.Create('c'));
        Txt := 'before';
        asserterror E.WriteTo(Txt);
        Got := GetLastErrorCode() + '|' + Txt;
        if Got <> 'Argument|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueThroughNode()
    var
        E: XmlElement;
        N: XmlNode;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v'));
        N := E.AsXmlNode();
        Txt := 'before';
        asserterror N.WriteTo(Txt);
        Got := GetLastErrorCode() + '|' + Txt;
        if Got <> 'Argument|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueSetLater()
    var
        E: XmlElement;
        A: XmlAttribute;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        A := XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'default');
        A.Value('v');
        E.Add(A);
        Txt := 'before';
        asserterror E.WriteTo(Txt);
        Got := GetLastErrorCode() + '|' + Txt;
        if Got <> 'Argument|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueSetAttribute()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.SetAttribute('space', 'http://www.w3.org/XML/1998/namespace', 'v');
        Txt := 'before';
        asserterror E.WriteTo(Txt);
        Got := GetLastErrorCode() + '|' + Txt;
        if Got <> 'Argument|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueCollectionSet()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Attributes().Set('space', 'http://www.w3.org/XML/1998/namespace', 'v');
        Txt := 'before';
        asserterror E.WriteTo(Txt);
        Got := GetLastErrorCode() + '|' + Txt;
        if Got <> 'Argument|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_ResultUsed_Letter()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v'));
        Txt := 'before';
        Got := Format(E.WriteTo(Txt)) + '|' + Txt;
        if Got <> 'No|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_ResultUsed_Empty()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', ''));
        Txt := 'before';
        Got := Format(E.WriteTo(Txt)) + '|' + Txt;
        if Got <> 'No|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_ResultUsed_Upper()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'Default'));
        Txt := 'before';
        Got := Format(E.WriteTo(Txt)) + '|' + Txt;
        if Got <> 'No|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_ResultUsed_TwoWords()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'preserve default'));
        Txt := 'before';
        Got := Format(E.WriteTo(Txt)) + '|' + Txt;
        if Got <> 'No|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_ResultUsed_Document()
    var
        Doc: XmlDocument;
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v'));
        Doc := XmlDocument.Create();
        Doc.Add(E);
        Txt := 'before';
        Got := Format(Doc.WriteTo(Txt)) + '|' + Txt;
        if Got <> 'No|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_ResultUsed_Attribute()
    var
        A: XmlAttribute;
        Txt: Text;
        Got: Text;
    begin
        A := XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v');
        Txt := 'before';
        Got := Format(A.WriteTo(Txt)) + '|' + Txt;
        if Got <> 'No|before' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_Trimmed_Leading()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', ' preserve'));
        Got := Format(E.WriteTo(Txt)) + '|' + Txt;
        if Got <> 'Yes|<e xml:space="preserve" />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_Trimmed_Trailing()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'preserve '));
        Got := Format(E.WriteTo(Txt)) + '|' + Txt;
        if Got <> 'Yes|<e xml:space="preserve" />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_Trimmed_Both()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', ' default '));
        Got := Format(E.WriteTo(Txt)) + '|' + Txt;
        if Got <> 'Yes|<e xml:space="default" />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_Trimmed_Read()
    var
        Doc: XmlDocument;
        Txt: Text;
        E: XmlElement;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<e xml:space=" preserve "/>', Doc);
        Doc.GetRoot(E);
        E.WriteTo(Txt);
        Got := Txt;
        if Got <> '<e xml:space="preserve" />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InnerXmlKeepsSpaces()
    var
        E: XmlElement;
        P: XmlElement;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', ' preserve '));
        P := XmlElement.Create('p');
        P.Add(E);
        Got := P.InnerXml();
        if Got <> '<e xml:space=" preserve " />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueAttachedName()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        A := XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v');
        E.Add(A);
        Got := A.Name() + '|' + A.Value();
        if Got <> 'xml:space|v' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_CreateDefault()
    var
        A: XmlAttribute;
        Got: Text;
    begin
        asserterror A := XmlAttribute.Create('xmlns', 'http://www.w3.org/2000/xmlns/', 'urn:x');
        Got := GetLastErrorCode();
        if Got <> 'Argument' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_SetAttributeDefault()
    var
        E: XmlElement;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        asserterror E.SetAttribute('xmlns', 'http://www.w3.org/2000/xmlns/', 'urn:x');
        Got := GetLastErrorCode();
        if Got <> 'Argument' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_CreateEmptyValue()
    var
        A: XmlAttribute;
        Got: Text;
    begin
        asserterror A := XmlAttribute.Create('n', 'http://www.w3.org/2000/xmlns/', '');
        Got := GetLastErrorCode();
        if Got <> 'Argument' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_SetAttributeEmptyValue()
    var
        E: XmlElement;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        asserterror E.SetAttribute('n', 'http://www.w3.org/2000/xmlns/', '');
        Got := GetLastErrorCode();
        if Got <> 'Argument' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_CreateXmlNamespaceValue()
    var
        A: XmlAttribute;
        Got: Text;
    begin
        asserterror A := XmlAttribute.Create('n', 'http://www.w3.org/2000/xmlns/', 'http://www.w3.org/XML/1998/namespace');
        Got := GetLastErrorCode();
        if Got <> 'Argument' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_SetAttributeXmlNamespaceValue()
    var
        E: XmlElement;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        asserterror E.SetAttribute('n', 'http://www.w3.org/2000/xmlns/', 'http://www.w3.org/XML/1998/namespace');
        Got := GetLastErrorCode();
        if Got <> 'Argument' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_CreateXmlnsNamespaceValue()
    var
        A: XmlAttribute;
        Got: Text;
    begin
        asserterror A := XmlAttribute.Create('n', 'http://www.w3.org/2000/xmlns/', 'http://www.w3.org/2000/xmlns/');
        Got := GetLastErrorCode();
        if Got <> 'Argument' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_SetAttributeXmlnsNamespaceValue()
    var
        E: XmlElement;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        asserterror E.SetAttribute('n', 'http://www.w3.org/2000/xmlns/', 'http://www.w3.org/2000/xmlns/');
        Got := GetLastErrorCode();
        if Got <> 'Argument' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_CreateXmlOther()
    var
        A: XmlAttribute;
        Got: Text;
    begin
        asserterror A := XmlAttribute.Create('xml', 'http://www.w3.org/2000/xmlns/', 'urn:x');
        Got := GetLastErrorCode();
        if Got <> 'Argument' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_SetAttributeXmlOther()
    var
        E: XmlElement;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        asserterror E.SetAttribute('xml', 'http://www.w3.org/2000/xmlns/', 'urn:x');
        Got := GetLastErrorCode();
        if Got <> 'Argument' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure SetAttribute_XmlNamespace_Names()
    var
        E: XmlElement;
        A: XmlAttribute;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.SetAttribute('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        E.Attributes().Get('lang', 'http://www.w3.org/XML/1998/namespace', A);
        E.WriteTo(Txt);
        Got := A.Name() + '|' + A.NamespacePrefix() + '|' + Txt;
        if Got <> 'xml:lang|xml|<e xml:lang="en" />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure SetAttribute_XmlnsNamespace_Names()
    var
        E: XmlElement;
        A: XmlAttribute;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.SetAttribute('n', 'http://www.w3.org/2000/xmlns/', 'urn:x');
        E.Attributes().Get('n', 'http://www.w3.org/2000/xmlns/', A);
        E.WriteTo(Txt);
        Got := A.Name() + '|' + A.NamespacePrefix() + '|' + Txt;
        if Got <> 'xmlns:n|xmlns|<e xmlns:n="urn:x" />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure CollectionSet_XmlNamespace_Names()
    var
        E: XmlElement;
        A: XmlAttribute;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Attributes().Set('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        E.Attributes().Get('lang', 'http://www.w3.org/XML/1998/namespace', A);
        E.WriteTo(Txt);
        Got := A.Name() + '|' + A.NamespacePrefix() + '|' + Txt;
        if Got <> 'xml:lang|xml|<e xml:lang="en" />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure CollectionSet_XmlnsNamespace_Names()
    var
        E: XmlElement;
        A: XmlAttribute;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Attributes().Set('n', 'http://www.w3.org/2000/xmlns/', 'urn:x');
        E.Attributes().Get('n', 'http://www.w3.org/2000/xmlns/', A);
        E.WriteTo(Txt);
        Got := A.Name() + '|' + A.NamespacePrefix() + '|' + Txt;
        if Got <> 'xmlns:n|xmlns|<e xmlns:n="urn:x" />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure AttributeWritten_XmlNamespace()
    var
        A: XmlAttribute;
        Txt: Text;
        Got: Text;
    begin
        A := XmlAttribute.Create('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        A.WriteTo(Txt);
        Got := Txt;
        if Got <> 'xml:lang="en"' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_NeverUsedTable()
    var
        NT: XmlNameTable;
        NB: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NB := NT;
        NB.Add('abc');
        Got := Format(NT.Get('abc', Txt)) + '|' + Txt;
        if Got <> 'Yes|abc' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_UsedTable()
    var
        NT: XmlNameTable;
        NB: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        NB := NT;
        Got := Format(NB.Get('abc', Txt)) + '|' + Txt;
        if Got <> 'Yes|abc' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_TableThenClear()
    var
        NT: XmlNameTable;
        NB: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        NB := NT;
        Clear(NT);
        Got := Format(NT.Get('abc', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_UsedTableAssignedAway()
    var
        NT: XmlNameTable;
        NB: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        NB := NT;
        Clear(NB);
        Got := Format(NT.Get('abc', Txt)) + '|' + Txt;
        if Got <> 'Yes|abc' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_ManagersTable()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        NB: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.NameTable(Doc.NameTable());
        Mgr.AddNamespace('q', 'urn:q');
        NT := Mgr.NameTable();
        NB := NT;
        Got := Format(NB.Get('urn:q', Txt)) + '|' + Txt;
        if Got <> 'Yes|urn:q' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_ManagersTableReadTwice()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        NT: XmlNameTable;
        NB: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.NameTable(Doc.NameTable());
        Mgr.AddNamespace('q', 'urn:q');
        NT := Mgr.NameTable();
        NT := Mgr.NameTable();
        NB := NT;
        Got := Format(NB.Get('urn:q', Txt)) + '|' + Txt;
        if Got <> 'Yes|urn:q' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_ManagersTableAsArgument()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        Held: Codeunit "XNT Held";
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.NameTable(Doc.NameTable());
        Mgr.AddNamespace('q', 'urn:q');
        Got := Held.ReadParameter(Mgr.NameTable(), 'urn:q');
        if Got <> 'Yes|urn:q' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_DocumentTableAsArgument()
    var
        Doc: XmlDocument;
        Held: Codeunit "XNT Held";
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Got := Held.ReadParameter(Doc.NameTable(), 'urn:q-y29');
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_ResultOfAProcedure()
    var
        Held: Codeunit "XNT Held";
        Txt: Text;
        Got: Text;
    begin
        Held.AddName();
        Got := Format(Held.Table().Get('abc', Txt)) + '|' + Txt;
        if Got <> 'Yes|abc' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_ArrayElementNobodyAssigned()
    var
        NT: XmlNameTable;
        Tables: array[2] of XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        Tables[1] := NT;
        NT.Add('abc');
        Got := Format(Tables[2].Get('abc', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_ArrayElement()
    var
        NT: XmlNameTable;
        Tables: array[2] of XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        Tables[1] := NT;
        Got := Format(NT.Get('abc', Txt)) + '|' + Txt;
        if Got <> 'Yes|abc' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_ManagerTakesTable()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        MgrB: XmlNamespaceManager;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        MgrB := Mgr;
        Mgr.NameTable(Doc.NameTable());
        Got := Format(MgrB.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_ManagerCopyTakesTable()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        MgrB: XmlNamespaceManager;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        MgrB := Mgr;
        MgrB.NameTable(Doc.NameTable());
        Got := Format(Mgr.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Copy_ManagerTakesTable_SelectNodes()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        MgrB: XmlNamespaceManager;
        L: XmlNodeList;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        MgrB := Mgr;
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Doc.SelectNodes('//p:b', MgrB, L));
        if Got <> 'No' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Held_1_Make()
    var
        Held: Codeunit "XNT Held";
        Got: Text;
    begin
        Held.Make();
        Got := 'made';
        if Got <> 'made' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Held_2_ClearedVariable()
    var
        Held: Codeunit "XNT Held";
        Got: Text;
    begin
        Got := Held.ReadCleared();
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Held_3_DocumentTableAfterAdd()
    var
        Held: Codeunit "XNT Held";
        Got: Text;
    begin
        Got := Held.ReadTable();
        if Got <> 'Yes|x' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Held_4_ManagerLookup()
    var
        Held: Codeunit "XNT Held";
        Got: Text;
    begin
        Got := Held.ReadManager();
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Held_5_ManagerSelect()
    var
        Held: Codeunit "XNT Held";
        Got: Text;
    begin
        Got := Held.SelectWithManager();
        if Got <> 'No' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Held_6_AttributeName()
    var
        Held: Codeunit "XNT Held";
        Got: Text;
    begin
        Got := Held.ReadAttributeName();
        if Got <> 'xml:lang' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Held_7_ElementWritten()
    var
        Held: Codeunit "XNT Held";
        Got: Text;
    begin
        Got := Held.WriteElement();
        if Got <> '<e xml:lang="en" />' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Held_8_ScopeAfterPinnedLoss()
    var
        Held: Codeunit "XNT Held";
        Got: Text;
    begin
        Got := Held.PushAndPop();
        if Got <> 'done' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Held_9_LookupAfterScope()
    var
        Held: Codeunit "XNT Held";
        Got: Text;
    begin
        Got := Held.ReadScoped();
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_ListAdd()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        L.Add(Mgr);
        Mgr.NameTable(Doc.NameTable());
        Got := Format(L.Get(1).LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_ListAdd_AfterTheLoss()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        L.Add(Mgr);
        Got := Format(L.Get(1).LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_ListAdd_ItemTakes()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        L.Add(Mgr);
        L.Get(1).NameTable(Doc.NameTable());
        Got := Format(Mgr.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_ListAdd_DeclaredAfter()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        L.Add(Mgr);
        Mgr.AddNamespace('p', 'urn:p2');
        Got := Format(L.Get(1).LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'Yes|urn:p2' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_ListAdd_SelectNodes()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
        Nodes: XmlNodeList;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        L.Add(Mgr);
        Got := Format(Doc.SelectNodes('//p:b', L.Get(1), Nodes));
        if Got <> 'No' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_ListGetVar()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        MgrB: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        L.Add(Mgr);
        L.Get(1, MgrB);
        Got := Format(MgrB.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_ListForeach()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        MgrB: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        L.Add(Mgr);
        foreach MgrB in L do
            Got := Format(MgrB.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_ListInsert()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        L.Insert(1, Mgr);
        Got := Format(L.Get(1).LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_ListSet()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        MgrB: XmlNamespaceManager;
        Other: XmlNamespaceManager;
        Txt: Text;
        L: List of [XmlNamespaceManager];
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        L.Add(Other);
        L.Set(1, Mgr);
        Got := Format(L.Get(1).LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_ListSetOld()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        MgrB: XmlNamespaceManager;
        Other: XmlNamespaceManager;
        Txt: Text;
        L: List of [XmlNamespaceManager];
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        L.Add(Mgr);
        L.Set(1, Other, MgrB);
        Got := Format(MgrB.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_ListAddRangeList()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
        L2: List of [XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        L2.Add(Mgr);
        L.AddRange(L2);
        Got := Format(L.Get(1).LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_ListAddRangeValues()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        Other: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        L.AddRange(Mgr, Other);
        Got := Format(L.Get(1).LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_DictionaryAdd()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        Di: Dictionary of [Text, XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Di.Add('k', Mgr);
        Mgr.NameTable(Doc.NameTable());
        Got := Format(Di.Get('k').LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_DictionaryAdd_DeclaredAfter()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        Di: Dictionary of [Text, XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Di.Add('k', Mgr);
        Mgr.AddNamespace('p', 'urn:p2');
        Got := Format(Di.Get('k').LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'Yes|urn:p2' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_DictionaryGetVar()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        MgrB: XmlNamespaceManager;
        Di: Dictionary of [Text, XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Di.Add('k', Mgr);
        Di.Get('k', MgrB);
        Got := Format(MgrB.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_DictionaryForeach()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        MgrB: XmlNamespaceManager;
        Di: Dictionary of [Text, XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Di.Add('k', Mgr);
        foreach MgrB in Di.Values() do
            Got := Format(MgrB.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_DictionarySet()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        Di: Dictionary of [Text, XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Di.Set('k', Mgr);
        Got := Format(Di.Get('k').LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_DictionarySetOld()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        MgrB: XmlNamespaceManager;
        Other: XmlNamespaceManager;
        Txt: Text;
        Di: Dictionary of [Text, XmlNamespaceManager];
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.NameTable(Doc.NameTable());
        Di.Add('k', Mgr);
        Di.Set('k', Other, MgrB);
        Got := Format(MgrB.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_TableFromList_IntoManager()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        LT: List of [XmlNameTable];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        LT.Add(Doc.NameTable());
        Mgr.NameTable(LT.Get(1));
        Got := Format(Mgr.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Collected_TableFromDictionary_IntoManager()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        DT: Dictionary of [Text, XmlNameTable];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a xmlns:p="urn:p"><p:b/></a>', Doc);
        Mgr.AddNamespace('p', 'urn:p');
        DT.Add('k', Doc.NameTable());
        Mgr.NameTable(DT.Get('k'));
        Got := Format(Mgr.LookupNamespace('p', Txt)) + '|' + Txt;
        if Got <> 'No|' then
            Error('got [%1]', Got);
    end;
}

codeunit 50102 "XNT Refused"
{
    Subtype = Test;

    [Test]
    procedure DocumentTable_OfDocumentWithContent()
    var
        Doc: XmlDocument;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a><b/></a>', Doc);
        Got := Format(Doc.NameTable().Get('urn:x', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueToStream()
    var
        E: XmlElement;
        Rec: Record "XNT Blob" temporary;
        OutS: OutStream;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v'));
        Rec.Data.CreateOutStream(OutS);
        E.WriteTo(OutS);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueToStream_ResultUsed()
    var
        E: XmlElement;
        Rec: Record "XNT Blob" temporary;
        OutS: OutStream;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v'));
        Rec.Data.CreateOutStream(OutS);
        if not E.WriteTo(OutS) then
            Got := 'No';
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueAttributeToStream()
    var
        A: XmlAttribute;
        Rec: Record "XNT Blob" temporary;
        OutS: OutStream;
        Got: Text;
    begin
        A := XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v');
        Rec.Data.CreateOutStream(OutS);
        A.WriteTo(OutS);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueInnerXml()
    var
        E: XmlElement;
        P: XmlElement;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v'));
        P := XmlElement.Create('p');
        P.Add(E);
        Got := P.InnerXml();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueDetachedName()
    var
        A: XmlAttribute;
        Got: Text;
    begin
        A := XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v');
        Got := A.Name();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure XmlSpace_InvalidValueDetachedPrefix()
    var
        A: XmlAttribute;
        Got: Text;
    begin
        A := XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'v');
        Got := A.NamespacePrefix();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_ValueEmptiedLater()
    var
        A: XmlAttribute;
        Got: Text;
    begin
        A := XmlAttribute.Create('n', 'http://www.w3.org/2000/xmlns/', 'urn:x');
        A.Value('');
        Got := A.Name();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_CollectionSetDefault()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Attributes().Set('xmlns', 'http://www.w3.org/2000/xmlns/', 'urn:x');
        E.WriteTo(Txt);
        Got := Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure XmlnsNamespace_CollectionSetEmpty()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Attributes().Set('n', 'http://www.w3.org/2000/xmlns/', '');
        E.WriteTo(Txt);
        Got := Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Prefix_SetAttribute_DeclaredAfter()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.SetAttribute('k', 'urn:x', 'v');
        E.Add(XmlAttribute.CreateNamespaceDeclaration('n', 'urn:x'));
        E.Attributes().Get('k', 'urn:x', A);
        Got := A.NamespacePrefix();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Prefix_ElementInAnotherNamespace()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E := XmlElement.Create('e', 'urn:y');
        E.Add(A);
        Got := A.NamespacePrefix();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Prefix_ReadDefaultDeclaration()
    var
        Doc: XmlDocument;
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<e xmlns="urn:x"/>', Doc);
        Doc.GetRoot(E);
        E.Remove();
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E.Add(A);
        Got := A.NamespacePrefix();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Name_ReadDefaultDeclaration()
    var
        Doc: XmlDocument;
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<e xmlns="urn:x"/>', Doc);
        Doc.GetRoot(E);
        E.Remove();
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E.Add(A);
        Got := A.Name();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure AttributeWritten_ElementInTheNamespace()
    var
        E: XmlElement;
        A: XmlAttribute;
        Txt: Text;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E := XmlElement.Create('e', 'urn:x');
        E.Add(A);
        A.WriteTo(Txt);
        Got := Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure SetAttribute_XmlNamespace_ReplacesCreated()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        A := XmlAttribute.Create('lang', 'http://www.w3.org/XML/1998/namespace', 'de');
        E.Add(A);
        E.SetAttribute('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        Got := A.Value();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure SetAttribute_XmlNamespace_ReplacesBesideAnother()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.SetAttribute('k', 'w');
        E.Add(XmlAttribute.Create('lang', 'http://www.w3.org/XML/1998/namespace', 'de'));
        E.SetAttribute('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        E.WriteTo(Txt);
        Got := Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure SetAttribute_XmlNamespace_ReplacesRead()
    var
        Doc: XmlDocument;
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<e xml:lang="de"/>', Doc);
        Doc.GetRoot(E);
        E.SetAttribute('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        E.WriteTo(Txt);
        Got := Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure SetAttribute_Undeclared_Prefix()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.SetAttribute('k', 'urn:x', 'v');
        E.Attributes().Get('k', 'urn:x', A);
        Got := A.NamespacePrefix();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure SetAttribute_Declared_Name()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.CreateNamespaceDeclaration('n', 'urn:x'));
        E.SetAttribute('k', 'urn:x', 'v');
        E.Attributes().Get('k', 'urn:x', A);
        Got := A.Name();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectionSet_XmlNamespace_ReplacesCreated()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        A := XmlAttribute.Create('lang', 'http://www.w3.org/XML/1998/namespace', 'de');
        E.Add(A);
        E.Attributes().Set('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        Got := A.Value();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectionSet_XmlNamespace_ReplacesBesideAnother()
    var
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.SetAttribute('k', 'w');
        E.Add(XmlAttribute.Create('lang', 'http://www.w3.org/XML/1998/namespace', 'de'));
        E.Attributes().Set('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        E.WriteTo(Txt);
        Got := Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectionSet_XmlNamespace_ReplacesRead()
    var
        Doc: XmlDocument;
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<e xml:lang="de"/>', Doc);
        Doc.GetRoot(E);
        E.Attributes().Set('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        E.WriteTo(Txt);
        Got := Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectionSet_Undeclared_Prefix()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Attributes().Set('k', 'urn:x', 'v');
        E.Attributes().Get('k', 'urn:x', A);
        Got := A.NamespacePrefix();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectionSet_Declared_Name()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.CreateNamespaceDeclaration('n', 'urn:x'));
        E.Attributes().Set('k', 'urn:x', 'v');
        E.Attributes().Get('k', 'urn:x', A);
        Got := A.Name();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Prefix_ElementInTheNamespace()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E := XmlElement.Create('e', 'urn:x');
        E.Add(A);
        Got := A.NamespacePrefix();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure AttributeWritten_AttachedUndeclared()
    var
        E: XmlElement;
        A: XmlAttribute;
        Txt: Text;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E := XmlElement.Create('e');
        E.Add(A);
        A.WriteTo(Txt);
        Got := Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure AttributeWritten_AttachedDeclared()
    var
        E: XmlElement;
        A: XmlAttribute;
        Txt: Text;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.CreateNamespaceDeclaration('n', 'urn:x'));
        E.Add(A);
        A.WriteTo(Txt);
        Got := Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure XmlNamespace_SetAttributeReplacesOneOfTwo()
    var
        E: XmlElement;
        Txt: Text;
        Doc: XmlDocument;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<e xml:lang="de" k="w"/>', Doc);
        Doc.GetRoot(E);
        E.SetAttribute('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        E.WriteTo(Txt);
        Got := Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_MissOnEditedDocument()
    var
        Doc: XmlDocument;
        E: XmlElement;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Doc.GetRoot(E);
        E.SetAttribute('x', '1');
        Got := Format(Doc.NameTable().Get('urn:x', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DocumentThroughVariant()
    var
        Doc: XmlDocument;
        V: Variant;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        V := Doc;
        Got := Format(V);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure StrSubstNo_Document()
    var
        Doc: XmlDocument;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Got := StrSubstNo('%1', Doc);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DocumentStandard9()
    var
        Doc: XmlDocument;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Got := Format(Doc, 0, 9);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DocumentWithLength()
    var
        Doc: XmlDocument;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Got := Format(Doc, 5);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DocumentWithChild()
    var
        Doc: XmlDocument;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a><b/></a>', Doc);
        Got := Format(Doc);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DocumentWithEndTag()
    var
        Doc: XmlDocument;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a></a>', Doc);
        Got := Format(Doc);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DocumentWithDeclaration()
    var
        Doc: XmlDocument;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<?xml version="1.0" encoding="utf-8"?><a/>', Doc);
        Got := Format(Doc);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DocumentUsedButEmpty()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        Got: Text;
    begin
        Doc.SelectNodes('/a', L);
        Got := Format(Doc);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DetachedElement()
    var
        E: XmlElement;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        Got := Format(E);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_AssignedNode()
    var
        E: XmlElement;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        Got := Format(E.AsXmlNode());
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_ClearedNode()
    var
        E: XmlElement;
        N: XmlNode;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        N := E.AsXmlNode();
        Clear(N);
        asserterror Got := Format(N);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_ClearedElement()
    var
        E: XmlElement;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        Clear(E);
        asserterror Got := Format(E);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_ClearedDocument()
    var
        Doc: XmlDocument;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Clear(Doc);
        asserterror Got := Format(Doc);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_NeverAssignedElementCleared()
    var
        E: XmlElement;
        Got: Text;
    begin
        Clear(E);
        asserterror Got := Format(E);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_ElementAfterGetRootFoundNothing()
    var
        Doc: XmlDocument;
        E: XmlElement;
        Got: Text;
    begin
        if Doc.GetRoot(E) then;
        asserterror Got := Format(E);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_ElementAfterGetParentFoundNothing()
    var
        E: XmlElement;
        P: XmlElement;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        if E.GetParent(P) then;
        asserterror Got := Format(P);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DocumentAfterGetDocumentFoundNothing()
    var
        Doc: XmlDocument;
        E: XmlElement;
        Got: Text;
    begin
        E := XmlElement.Create('e');
        if E.GetDocument(Doc) then;
        asserterror Got := Format(Doc);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DocumentAfterFailedRead()
    var
        Doc: XmlDocument;
        Got: Text;
    begin
        if XmlDocument.ReadFrom('<a', Doc) then;
        asserterror Got := Format(Doc);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DocumentAfterReadOfNeverOpenedStream()
    var
        Doc: XmlDocument;
        InS: InStream;
        Got: Text;
    begin
        asserterror XmlDocument.ReadFrom(InS, Doc);
        asserterror Got := Format(Doc);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DocumentAfterOptionsReadOfNeverOpenedStream()
    var
        Doc: XmlDocument;
        InS: InStream;
        Opt: XmlReadOptions;
        Got: Text;
    begin
        asserterror XmlDocument.ReadFrom(InS, Opt, Doc);
        asserterror Got := Format(Doc);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_NodeAfterListGetOutOfRange()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Doc.SelectNodes('/b', L);
        if L.Get(1, N) then;
        asserterror Got := Format(N);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_NodeAfterRaisingListGet()
    var
        L: XmlNodeList;
        N: XmlNode;
        Got: Text;
    begin
        asserterror L.Get(1, N);
        asserterror Got := Format(N);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_NodeAfterSelectFoundNothing()
    var
        Doc: XmlDocument;
        N: XmlNode;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        if Doc.SelectSingleNode('/b', N) then;
        asserterror Got := Format(N);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_NodeAfterRaisingSelect()
    var
        Doc: XmlDocument;
        N: XmlNode;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        asserterror Doc.SelectSingleNode('/b', N);
        asserterror Got := Format(N);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_NodeAfterRaisingSelectWithManager()
    var
        Doc: XmlDocument;
        N: XmlNode;
        Mgr: XmlNamespaceManager;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        asserterror Doc.SelectSingleNode('/b', Mgr, N);
        asserterror Got := Format(N);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_NodeAfterSelectOnAttribute()
    var
        A: XmlAttribute;
        N: XmlNode;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'v');
        if A.SelectSingleNode('.', N) then;
        asserterror Got := Format(N);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_CreatedDocument()
    var
        Doc: XmlDocument;
        Got: Text;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a'));
        Got := Format(Doc);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_RootOfCreatedDocument()
    var
        Doc: XmlDocument;
        E: XmlElement;
        Got: Text;
    begin
        Doc := XmlDocument.Create();
        E := XmlElement.Create('a');
        Doc.Add(E);
        Got := Format(E);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DocumentEditedDownToOneElement()
    var
        Doc: XmlDocument;
        E: XmlElement;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a x="1"/>', Doc);
        Doc.GetRoot(E);
        E.RemoveAllAttributes();
        Got := Format(Doc);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_DocumentChangedAndChangedBack()
    var
        Doc: XmlDocument;
        E: XmlElement;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Doc.GetRoot(E);
        E.SetAttribute('x', '1');
        E.RemoveAllAttributes();
        Got := Format(Doc);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure DocumentTable_OfCreatedDocument()
    var
        Doc: XmlDocument;
        Txt: Text;
        Got: Text;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a'));
        Got := Format(Doc.NameTable().Get('urn:x', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_AttachedAttribute()
    var
        E: XmlElement;
        A: XmlAttribute;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'v');
        E := XmlElement.Create('e');
        E.Add(A);
        Got := Format(A);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_NamespacedAttribute()
    var
        Got: Text;
    begin
        Got := Format(XmlAttribute.Create('k', 'urn:x', 'v'));
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_AttributeEscaped()
    var
        Got: Text;
    begin
        Got := Format(XmlAttribute.Create('k', 'a&b'));
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_AttachedText()
    var
        E: XmlElement;
        T: XmlText;
        Got: Text;
    begin
        T := XmlText.Create('t');
        E := XmlElement.Create('e');
        E.Add(T);
        Got := Format(T);
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_TextEscaped()
    var
        Got: Text;
    begin
        Got := Format(XmlText.Create('a&b'));
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_Comment()
    var
        Got: Text;
    begin
        Got := Format(XmlComment.Create('c'));
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_UnassignedAttribute()
    var
        A: XmlAttribute;
        Got: Text;
    begin
        asserterror Got := Format(A);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Format_UnassignedText()
    var
        T: XmlText;
        Got: Text;
    begin
        asserterror Got := Format(T);
        Got := GetLastErrorCode();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Prefix_DeclaredOnTheParent()
    var
        E: XmlElement;
        A: XmlAttribute;
        N: XmlNode;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.CreateNamespaceDeclaration('n', 'urn:x'));
        E.Add(XmlElement.Create('c'));
        E.GetChildElements().Get(1, N);
        N.AsXmlElement().Add(A);
        Got := A.NamespacePrefix();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure Name_DeclaredOnTheParent()
    var
        E: XmlElement;
        A: XmlAttribute;
        N: XmlNode;
        Got: Text;
    begin
        A := XmlAttribute.Create('k', 'urn:x', 'v');
        E := XmlElement.Create('r');
        E.Add(XmlAttribute.CreateNamespaceDeclaration('n', 'urn:x'));
        E.Add(XmlElement.Create('c'));
        E.GetChildElements().Get(1, N);
        N.AsXmlElement().Add(A);
        Got := A.Name();
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ArrayElement_AddThenGetOther()
    var
        Tables: array[2] of XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        Tables[1].Add('abc');
        Got := Format(Tables[2].Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ArrayElement_AddThroughACopy()
    var
        NT: XmlNameTable;
        Tables: array[2] of XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT := Tables[1];
        NT.Add('abc');
        Got := Format(Tables[2].Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ArrayElement_TakenByAManager()
    var
        Mgr: XmlNamespaceManager;
        Tables: array[2] of XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        Mgr.NameTable(Tables[1]);
        Got := Format(Tables[2].Get('xml', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ArrayElement_Cleared()
    var
        NT: XmlNameTable;
        Tables: array[2] of XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        Tables[1] := NT;
        Clear(Tables[1]);
        Got := Format(Tables[1].Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ArrayElement_ClearedInProcedure()
    var
        Held: Codeunit "XNT Held";
        NT: XmlNameTable;
        Tables: array[2] of XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        Tables[1] := NT;
        Held.ClearIt(Tables[1]);
        Got := Format(Tables[1].Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ArrayElement_ClearedAndReadInProcedure()
    var
        Held: Codeunit "XNT Held";
        NT: XmlNameTable;
        Tables: array[2] of XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        Tables[1] := NT;
        Held.ClearAndRead(Tables[1]);
        Got := Format(Tables[1].Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_Array_Cleared()
    var
        NT: XmlNameTable;
        Tables: array[2] of XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        Tables[1] := NT;
        Clear(Tables);
        Got := Format(Tables[1].Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_CopyArray()
    var
        NT: XmlNameTable;
        Tables: array[2] of XmlNameTable;
        Others: array[2] of XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        Tables[1] := NT;
        CopyArray(Others, Tables, 1);
        Got := Format(Others[1].Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ArrayAsArgument()
    var
        Held: Codeunit "XNT Held";
        NT: XmlNameTable;
        Tables: array[2] of XmlNameTable;
        Got: Text;
    begin
        NT.Add('abc');
        Tables[1] := NT;
        Got := Held.ReadArray(Tables, 'abc');
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ArrayAsVarArgument()
    var
        Held: Codeunit "XNT Held";
        NT: XmlNameTable;
        Tables: array[2] of XmlNameTable;
        Got: Text;
    begin
        NT.Add('abc');
        Tables[1] := NT;
        Got := Held.ReadVarArray(Tables, 'abc');
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ListAdd()
    var
        NT: XmlNameTable;
        LT: List of [XmlNameTable];
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        LT.Add(NT);
        Got := Format(LT.Get(1).Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ListAdd_Variable()
    var
        NT: XmlNameTable;
        LT: List of [XmlNameTable];
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        LT.Add(NT);
        Got := Format(NT.Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ListAdd_AddedAfter()
    var
        NT: XmlNameTable;
        LT: List of [XmlNameTable];
        Txt: Text;
        Got: Text;
    begin
        LT.Add(NT);
        NT.Add('abc');
        Got := Format(LT.Get(1).Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ListGetVar()
    var
        NT: XmlNameTable;
        NB: XmlNameTable;
        LT: List of [XmlNameTable];
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        LT.Add(NT);
        LT.Get(1, NB);
        Got := Format(NB.Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ListForeach()
    var
        NT: XmlNameTable;
        NB: XmlNameTable;
        LT: List of [XmlNameTable];
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        LT.Add(NT);
        foreach NB in LT do
            Got := Format(NB.Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ListInsert()
    var
        NT: XmlNameTable;
        LT: List of [XmlNameTable];
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        LT.Insert(1, NT);
        Got := Format(LT.Get(1).Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_ListAddRange()
    var
        NT: XmlNameTable;
        NB: XmlNameTable;
        LT: List of [XmlNameTable];
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        LT.AddRange(NT, NB);
        Got := Format(LT.Get(1).Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_DocumentTable()
    var
        Doc: XmlDocument;
        LT: List of [XmlNameTable];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        LT.Add(Doc.NameTable());
        Got := Format(LT.Get(1).Get('urn:q-y29', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_DictionaryAdd()
    var
        NT: XmlNameTable;
        DT: Dictionary of [Text, XmlNameTable];
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        DT.Add('k', NT);
        Got := Format(DT.Get('k').Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_DictionarySet()
    var
        NT: XmlNameTable;
        DT: Dictionary of [Text, XmlNameTable];
        Txt: Text;
        Got: Text;
    begin
        NT.Add('abc');
        DT.Set('k', NT);
        Got := Format(DT.Get('k').Get('abc', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_OfAManager()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        Mgr.NameTable(Doc.NameTable());
        Mgr.AddNamespace('q', 'urn:q');
        L.Add(Mgr);
        Got := Format(L.Get(1).NameTable().Get('urn:q', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;

    [Test]
    procedure CollectedTable_TakenByAManagerInAList()
    var
        Doc: XmlDocument;
        Mgr: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
        NT: XmlNameTable;
        Txt: Text;
        Got: Text;
    begin
        XmlDocument.ReadFrom('<a/>', Doc);
        L.Add(Mgr);
        NT := Doc.NameTable();
        Mgr.NameTable(NT);
        Mgr.AddNamespace('q', 'urn:q');
        Got := Format(NT.Get('urn:q', Txt)) + '|' + Txt;
        Error('no measured answer, got [%1]', Got);
    end;
}

table 50100 "XNT Blob"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Data; Blob) { }
    }
}

codeunit 50103 "XNT Held"
{
    SingleInstance = true;

    var
        NT: XmlNameTable;
        DocumentTable: XmlNameTable;
        Named: XmlNameTable;
        Mgr: XmlNamespaceManager;
        MgrScoped: XmlNamespaceManager;
        Doc: XmlDocument;
        E: XmlElement;
        A: XmlAttribute;
        Txt: Text;

    procedure AddName()
    begin
        Named.Add('abc');
    end;

    procedure Table(): XmlNameTable
    begin
        exit(Named);
    end;

    procedure ReadParameter(Table: XmlNameTable; Name: Text): Text
    var
        Own: XmlNameTable;
        Found: Text;
    begin
        Own := Table;
        exit(Format(Own.Get(Name, Found)) + '|' + Found);
    end;

    procedure ClearIt(var Table: XmlNameTable)
    begin
        Clear(Table);
    end;

    procedure ClearAndRead(var Table: XmlNameTable)
    var
        Found: Text;
    begin
        Clear(Table);
        if Table.Get('abc', Found) then
            Error('the cleared table holds abc');
    end;

    procedure ReadArray(Tables: array[2] of XmlNameTable; Name: Text): Text
    var
        Found: Text;
    begin
        exit(Format(Tables[1].Get(Name, Found)) + '|' + Found);
    end;

    procedure ReadVarArray(var Tables: array[2] of XmlNameTable; Name: Text): Text
    var
        Found: Text;
    begin
        exit(Format(Tables[1].Get(Name, Found)) + '|' + Found);
    end;

    procedure Make()
    begin
        NT.Add('abc');
        Clear(NT);
        XmlDocument.ReadFrom('<a/>', Doc);
        DocumentTable := Doc.NameTable();
        DocumentTable.Add('x');
        Mgr.AddNamespace('p', 'urn:p');
        Mgr.AddNamespace('q', 'urn:q');
        Mgr.NameTable(Doc.NameTable());
        A := XmlAttribute.Create('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
        E := XmlElement.Create('e');
        E.SetAttribute('lang', 'http://www.w3.org/XML/1998/namespace', 'en');
    end;

    procedure PushAndPop(): Text
    begin
        MgrScoped.AddNamespace('p', 'urn:p');
        MgrScoped.NameTable(Doc.NameTable());
        MgrScoped.PushScope();
        MgrScoped.PopScope();
        exit('done');
    end;

    procedure ReadScoped(): Text
    begin
        Txt := '';
        exit(Format(MgrScoped.LookupNamespace('p', Txt)) + '|' + Txt);
    end;

    procedure ReadCleared(): Text
    begin
        Txt := '';
        exit(Format(NT.Get('abc', Txt)) + '|' + Txt);
    end;

    procedure ReadTable(): Text
    begin
        exit(Format(DocumentTable.Get('x', Txt)) + '|' + Txt);
    end;

    procedure ReadManager(): Text
    begin
        Txt := '';
        exit(Format(Mgr.LookupNamespace('p', Txt)) + '|' + Txt);
    end;

    procedure SelectWithManager(): Text
    var
        L: XmlNodeList;
    begin
        exit(Format(Doc.SelectNodes('//p:b', Mgr, L)));
    end;

    procedure ReadAttributeName(): Text
    begin
        exit(A.Name());
    end;

    procedure WriteElement(): Text
    begin
        E.WriteTo(Txt);
        exit(Txt);
    end;
}

