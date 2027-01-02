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

    // Main writes this one without a flag; also first.
    [Test]
    procedure SystemEmptyByCreateOfThree()
    var
        M: Text;
    begin
        Dt := XmlDocumentType.Create('r', 'p', '');
        Dt.WriteTo(M);
        if M <> '<!DOCTYPE r PUBLIC "p" "">' then
            Error('got %1', M);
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

    local procedure Formats(Want: Text)
    var
        V: Variant;
    begin
        if Format(Dt) <> Want then
            Error('Format %1', Format(Dt));
        if StrSubstNo('%1', Dt) <> Want then
            Error('StrSubstNo %1', StrSubstNo('%1', Dt));
        if Format(Dt, 0, 9) <> Want then
            Error('Format 9 %1', Format(Dt, 0, 9));
        V := Dt;
        if Format(V) <> Want then
            Error('Format of a Variant %1', Format(V));
    end;

    [Test]
    procedure FormatNothingPresent()
    begin
        Dt := XmlDocumentType.Create('r');
        Formats('<!DOCTYPE r >');
    end;

    [Test]
    procedure FormatPublicOnly()
    begin
        Dt := XmlDocumentType.Create('r', 'p');
        Formats('<!DOCTYPE r PUBLIC "p" "">');
    end;

    [Test]
    procedure FormatSystemOnly()
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetSystemId('s');
        Formats('<!DOCTYPE r SYSTEM "s">');
    end;

    [Test]
    procedure FormatPublicAndSystem()
    begin
        Dt := XmlDocumentType.Create('r', 'p', 's');
        Formats('<!DOCTYPE r PUBLIC "p" "s">');
    end;

    [Test]
    procedure FormatSubsetOnly()
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetInternalSubset('i');
        Formats('<!DOCTYPE r [i]>');
    end;

    [Test]
    procedure FormatSubsetEmpty()
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetInternalSubset('');
        Formats('<!DOCTYPE r []>');
    end;

    [Test]
    procedure FormatThreeBySetters()
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetPublicId('p');
        Dt.SetSystemId('s');
        Dt.SetInternalSubset('i');
        Formats('<!DOCTYPE r PUBLIC "p" "s"[i]>');
    end;

    // Made with four arguments: pinned, must stay clean.
    [Test]
    procedure FormatFourArguments()
    begin
        Dt := XmlDocumentType.Create('r', 'p', 's', 'i');
        Formats('<!DOCTYPE r PUBLIC "p" "s"[i]>');
    end;

    // All three present and read by statement getters: pinned, must stay clean.
    [Test]
    procedure SettersCompleteTheType()
    var
        N: Text;
        M: Text;
    begin
        Dt := XmlDocumentType.Create('r', '');
        Dt.SetPublicId('p');
        Dt.SetSystemId('s');
        Dt.SetInternalSubset('i');
        Dt.GetPublicId(N);
        Dt.WriteTo(M);
        if N + M <> 'p<!DOCTYPE r PUBLIC "p" "s"[i]>' then
            Error('got %1', N + M);
    end;

    local procedure Written(Want: Text)
    var
        M: Text;
    begin
        Dt.WriteTo(M);
        if M <> Want then
            Error('got %1', M);
    end;

    [Test]
    procedure PublicAndSubsetIsWritten()
    begin
        Dt := XmlDocumentType.Create('r', 'p');
        Dt.SetInternalSubset('i');
        Written('<!DOCTYPE r PUBLIC "p" ""[i]>');
    end;

    [Test]
    procedure SystemAndSubsetIsWritten()
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetSystemId('s');
        Dt.SetInternalSubset('i');
        Written('<!DOCTYPE r SYSTEM "s"[i]>');
    end;

    [Test]
    procedure QuotedSystemOfThree()
    begin
        Dt := XmlDocumentType.Create('r', 'p', 'a"b');
        Written('<!DOCTYPE r PUBLIC "p" "a"b">');
    end;

    [Test]
    procedure QuotedSystemOfFour()
    begin
        Dt := XmlDocumentType.Create('r', 'p', 'a"b', 'i');
        Written('<!DOCTYPE r PUBLIC "p" "a"b"[i]>');
    end;

    [Test]
    procedure QuotedPublicRaises()
    var
        M: Text;
    begin
        Dt := XmlDocumentType.Create('r', 'a"b');
        asserterror Dt.WriteTo(M);
        if GetLastErrorText() <> 'Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLArgumentException'' was thrown.' then
            Error('got %1', GetLastErrorText());
    end;

    [Test]
    procedure SubsetOnlyInADocumentWrite()
    var
        Doc: XmlDocument;
        M: Text;
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetInternalSubset('i');
        Doc := XmlDocument.Create();
        Doc.Add(Dt);
        Doc.Add(XmlElement.Create('r'));
        Doc.WriteTo(M);
        if StrPos(M, '<!DOCTYPE r [i]>') = 0 then
            Error('got %1', M);
    end;

    [Test]
    procedure SystemEmptiedBySetterOfThree()
    begin
        Dt := XmlDocumentType.Create('r', 'p', 's');
        Dt.SetSystemId('');
        Written('<!DOCTYPE r PUBLIC "p" "">');
    end;
}
