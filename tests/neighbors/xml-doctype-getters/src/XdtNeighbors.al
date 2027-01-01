codeunit 78620 "XDT Neighbors"
{
    Subtype = Test;

    var
        Dt: XmlDocumentType;

    local procedure One(Present: Boolean; Value: Text): Text
    begin
        if Present then
            exit('[' + Value + ']');
        exit('-' + Value);
    end;

    local procedure Members(): Text
    var
        N: Text;
        P: Text;
        S: Text;
        I: Text;
        M: Text;
        R: Text;
    begin
        P := 'K';
        S := 'K';
        I := 'K';
        R := One(Dt.GetName(N), N);
        R += One(Dt.GetPublicId(P), P);
        R += One(Dt.GetSystemId(S), S);
        R += One(Dt.GetInternalSubset(I), I);
        Dt.WriteTo(M);
        exit(R + M);
    end;

    local procedure Check(Want: Text)
    var
        Got: Text;
    begin
        Got := Members();
        if Got <> Want then
            Error('got %1', Got);
    end;

    // Four arguments: pinned before this change, must stay clean. First, so no refusal runs before them.
    [Test]
    procedure Create4_AllPresent()
    begin
        Dt := XmlDocumentType.Create('r', 'p', 's', 'i');
        Check('[r][p][s][i]<!DOCTYPE r PUBLIC "p" "s"[i]>');
    end;

    [Test]
    procedure Create4_Setters()
    begin
        Dt := XmlDocumentType.Create('r', 'p', 's', 'i');
        Dt.SetName('n');
        Dt.SetPublicId('p2');
        Dt.SetSystemId('s2');
        Dt.SetInternalSubset('i2');
        Check('[n][p2][s2][i2]<!DOCTYPE n PUBLIC "p2" "s2"[i2]>');
    end;

    // Raised on main too; also first.
    [Test]
    procedure AbsentGetterAsStatementRaises()
    var
        N: Text;
    begin
        Dt := XmlDocumentType.Create('r');
        asserterror Dt.GetPublicId(N);
        if GetLastErrorText() <> 'Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLMemberNotInitializedException'' was thrown.' then
            Error('got %1', GetLastErrorText());
    end;

    [Test]
    procedure Create1_NothingPresent()
    begin
        Dt := XmlDocumentType.Create('r');
        Check('[r]-K-K-K<!DOCTYPE r >');
    end;

    [Test]
    procedure Create2_PublicPresent()
    begin
        Dt := XmlDocumentType.Create('r', 'p');
        Check('[r][p]-K-K<!DOCTYPE r PUBLIC "p" "">');
    end;

    [Test]
    procedure Create3_PublicAndSystemPresent()
    begin
        Dt := XmlDocumentType.Create('r', 'p', 's');
        Check('[r][p][s]-K<!DOCTYPE r PUBLIC "p" "s">');
    end;

    [Test]
    procedure Create2_EmptyPublicIsPresent()
    begin
        Dt := XmlDocumentType.Create('r', '');
        Check('[r][]-K-K<!DOCTYPE r PUBLIC "" "">');
    end;

    [Test]
    procedure Create3_EmptyIdentifiersArePresent()
    begin
        Dt := XmlDocumentType.Create('r', '', '');
        Check('[r][][]-K<!DOCTYPE r PUBLIC "" "">');
    end;

    [Test]
    procedure Create1_SetName()
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetName('n');
        Check('[n]-K-K-K<!DOCTYPE n >');
    end;

    [Test]
    procedure Create1_SetPublicId()
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetPublicId('p');
        Check('[r][p]-K-K<!DOCTYPE r PUBLIC "p" "">');
    end;

    [Test]
    procedure Create1_SetSystemId()
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetSystemId('s');
        Check('[r]-K[s]-K<!DOCTYPE r SYSTEM "s">');
    end;

    [Test]
    procedure Create1_SetSubset()
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetInternalSubset('i');
        Check('[r]-K-K[i]<!DOCTYPE r [i]>');
    end;

    [Test]
    procedure Create1_SetPublicIdEmpty()
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetPublicId('');
        Check('[r][]-K-K<!DOCTYPE r PUBLIC "" "">');
    end;

    [Test]
    procedure Create1_SetSubsetEmpty()
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetInternalSubset('');
        Check('[r]-K-K[]<!DOCTYPE r []>');
    end;

    [Test]
    procedure Create2_SetSystemId()
    begin
        Dt := XmlDocumentType.Create('r', 'p');
        Dt.SetSystemId('s');
        Check('[r][p][s]-K<!DOCTYPE r PUBLIC "p" "s">');
    end;

    [Test]
    procedure Create3_SetName()
    begin
        Dt := XmlDocumentType.Create('r', 'p', 's');
        Dt.SetName('n');
        Check('[n][p][s]-K<!DOCTYPE n PUBLIC "p" "s">');
    end;

    [Test]
    procedure Create3_SetPublicId()
    begin
        Dt := XmlDocumentType.Create('r', 'p', 's');
        Dt.SetPublicId('p2');
        Check('[r][p2][s]-K<!DOCTYPE r PUBLIC "p2" "s">');
    end;

    [Test]
    procedure Create3_SetSubset()
    begin
        Dt := XmlDocumentType.Create('r', 'p', 's');
        Dt.SetInternalSubset('i');
        Check('[r][p][s][i]<!DOCTYPE r PUBLIC "p" "s"[i]>');
    end;

    [Test]
    procedure AbsentGetterAfterCreate2AsStatementRaises()
    var
        S: Text;
    begin
        Dt := XmlDocumentType.Create('r', 'p');
        asserterror Dt.GetSystemId(S);
        if GetLastErrorText() <> 'Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLMemberNotInitializedException'' was thrown.' then
            Error('got %1', GetLastErrorText());
    end;

    [Test]
    procedure TypeReadBackFromADocument()
    var
        Doc: XmlDocument;
        Other: XmlDocumentType;
    begin
        Dt := XmlDocumentType.Create('r');
        Doc := XmlDocument.Create();
        Doc.Add(Dt);
        Doc.Add(XmlElement.Create('r'));
        Doc.GetDocumentType(Other);
        Dt := Other;
        Check('[r]-K-K-K<!DOCTYPE r >');
    end;

    [Test]
    procedure TypeThroughXmlNode()
    var
        Node: XmlNode;
    begin
        Dt := XmlDocumentType.Create('r', 'p', 's');
        Node := Dt.AsXmlNode();
        Dt := Node.AsXmlDocumentType();
        Check('[r][p][s]-K<!DOCTYPE r PUBLIC "p" "s">');
    end;

    [Test]
    procedure FiveCallsInADocumentWrite()
    var
        Doc: XmlDocument;
        M: Text;
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetSystemId('s');
        Doc := XmlDocument.Create();
        Doc.Add(Dt);
        Doc.Add(XmlElement.Create('r'));
        Doc.WriteTo(M);
        Error('got %1', M);
    end;
}
