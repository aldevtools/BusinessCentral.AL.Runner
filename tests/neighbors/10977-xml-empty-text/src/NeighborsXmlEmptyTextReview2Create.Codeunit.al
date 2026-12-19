codeunit 50799 "NXE Review2 Create"
{
    // Round 2: a node as the second argument of XmlElement.Create is content, not a namespace (corpus branch
    // probe-10977-xml-attr-create-cells, not pushed, Create_*; 27.5, 28.5 and 29.0 the same).
    Subtype = Test;

    var
        H: Codeunit "NXE Helpers";

    [Test]
    procedure Create_XmlText_AsSecondArgument_EmptyString()
    var
        Tx: XmlText;
    begin
        Tx := XmlText.Create('t');
        H.Check(H.Shape(XmlElement.Create('n', Tx, '')), '1|T|No|<n>t</n>');
    end;

    [Test]
    procedure Create_XmlText_AsSecondArgument_Text()
    var
        Tx: XmlText;
    begin
        Tx := XmlText.Create('t');
        H.Check(H.Shape(XmlElement.Create('n', Tx, 'x')), '1|T|No|<n>tx</n>');
    end;

    [Test]
    procedure Create_XmlText_AsSecondArgument_Element()
    var
        Tx: XmlText;
        El2: XmlElement;
    begin
        Tx := XmlText.Create('t');
        El2 := XmlElement.Create('d');
        H.Check(H.Shape(XmlElement.Create('n', Tx, El2)), '2|TE|No|<n>t<d /></n>');
    end;

    [Test]
    procedure Create_XmlText_AsSecondArgument_XmlText()
    var
        Tx: XmlText;
        Tx2: XmlText;
    begin
        Tx := XmlText.Create('t');
        Tx2 := XmlText.Create('u');
        H.Check(H.Shape(XmlElement.Create('n', Tx, Tx2)), '2|TT|No|<n>tu</n>');
    end;

    [Test]
    procedure Create_XmlElement_AsSecondArgument_EmptyString()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('c');
        H.Check(H.Shape(XmlElement.Create('n', El, '')), '1|E|No|<n>' + H.CrLf() + '  <c />' + H.CrLf() + '</n>');
    end;

    [Test]
    procedure Create_XmlElement_AsSecondArgument_Text()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('c');
        H.Check(H.Shape(XmlElement.Create('n', El, 'x')), '2|ET|No|<n>' + H.CrLf() + '  <c />x</n>');
    end;

    [Test]
    procedure Create_XmlElement_AsSecondArgument_Element()
    var
        El: XmlElement;
        El2: XmlElement;
    begin
        El := XmlElement.Create('c');
        El2 := XmlElement.Create('d');
        H.Check(H.Shape(XmlElement.Create('n', El, El2)), '2|EE|No|<n>' + H.CrLf() + '  <c />' + H.CrLf() + '  <d />' + H.CrLf() + '</n>');
    end;

    [Test]
    procedure Create_XmlElement_AsSecondArgument_XmlText()
    var
        El: XmlElement;
        Tx2: XmlText;
    begin
        El := XmlElement.Create('c');
        Tx2 := XmlText.Create('u');
        H.Check(H.Shape(XmlElement.Create('n', El, Tx2)), '2|ET|No|<n>' + H.CrLf() + '  <c />u</n>');
    end;

    [Test]
    procedure Create_XmlComment_AsSecondArgument_EmptyString()
    var
        Cm: XmlComment;
    begin
        Cm := XmlComment.Create('cm');
        H.Check(H.Shape(XmlElement.Create('n', Cm, '')), '1|C|No|<n>' + H.CrLf() + '  <!--cm-->' + H.CrLf() + '</n>');
    end;

    [Test]
    procedure Create_XmlComment_AsSecondArgument_Text()
    var
        Cm: XmlComment;
    begin
        Cm := XmlComment.Create('cm');
        H.Check(H.Shape(XmlElement.Create('n', Cm, 'x')), '2|CT|No|<n>' + H.CrLf() + '  <!--cm-->x</n>');
    end;

    [Test]
    procedure Create_XmlComment_AsSecondArgument_Element()
    var
        Cm: XmlComment;
        El2: XmlElement;
    begin
        Cm := XmlComment.Create('cm');
        El2 := XmlElement.Create('d');
        H.Check(H.Shape(XmlElement.Create('n', Cm, El2)), '2|CE|No|<n>' + H.CrLf() + '  <!--cm-->' + H.CrLf() + '  <d />' + H.CrLf() + '</n>');
    end;

    [Test]
    procedure Create_XmlComment_AsSecondArgument_XmlText()
    var
        Cm: XmlComment;
        Tx2: XmlText;
    begin
        Cm := XmlComment.Create('cm');
        Tx2 := XmlText.Create('u');
        H.Check(H.Shape(XmlElement.Create('n', Cm, Tx2)), '2|CT|No|<n>' + H.CrLf() + '  <!--cm-->u</n>');
    end;

    [Test]
    procedure Create_XmlCData_AsSecondArgument_EmptyString()
    var
        Cd: XmlCData;
    begin
        Cd := XmlCData.Create('cd');
        H.Check(H.Shape(XmlElement.Create('n', Cd, '')), '1|D|No|<n><![CDATA[cd]]></n>');
    end;

    [Test]
    procedure Create_XmlCData_AsSecondArgument_Text()
    var
        Cd: XmlCData;
    begin
        Cd := XmlCData.Create('cd');
        H.Check(H.Shape(XmlElement.Create('n', Cd, 'x')), '2|DT|No|<n><![CDATA[cd]]>x</n>');
    end;

    [Test]
    procedure Create_XmlCData_AsSecondArgument_Element()
    var
        Cd: XmlCData;
        El2: XmlElement;
    begin
        Cd := XmlCData.Create('cd');
        El2 := XmlElement.Create('d');
        H.Check(H.Shape(XmlElement.Create('n', Cd, El2)), '2|DE|No|<n><![CDATA[cd]]><d /></n>');
    end;

    [Test]
    procedure Create_XmlCData_AsSecondArgument_XmlText()
    var
        Cd: XmlCData;
        Tx2: XmlText;
    begin
        Cd := XmlCData.Create('cd');
        Tx2 := XmlText.Create('u');
        H.Check(H.Shape(XmlElement.Create('n', Cd, Tx2)), '2|DT|No|<n><![CDATA[cd]]>u</n>');
    end;

    [Test]
    procedure Create_XmlProcessingInstruction_AsSecondArgument_EmptyString()
    var
        Pi: XmlProcessingInstruction;
    begin
        Pi := XmlProcessingInstruction.Create('pi', 'data');
        H.Check(H.Shape(XmlElement.Create('n', Pi, '')), '1|P|No|<n>' + H.CrLf() + '  <?pi data?>' + H.CrLf() + '</n>');
    end;

    [Test]
    procedure Create_XmlProcessingInstruction_AsSecondArgument_Text()
    var
        Pi: XmlProcessingInstruction;
    begin
        Pi := XmlProcessingInstruction.Create('pi', 'data');
        H.Check(H.Shape(XmlElement.Create('n', Pi, 'x')), '2|PT|No|<n>' + H.CrLf() + '  <?pi data?>x</n>');
    end;

    [Test]
    procedure Create_XmlProcessingInstruction_AsSecondArgument_Element()
    var
        Pi: XmlProcessingInstruction;
        El2: XmlElement;
    begin
        Pi := XmlProcessingInstruction.Create('pi', 'data');
        El2 := XmlElement.Create('d');
        H.Check(H.Shape(XmlElement.Create('n', Pi, El2)), '2|PE|No|<n>' + H.CrLf() + '  <?pi data?>' + H.CrLf() + '  <d />' + H.CrLf() + '</n>');
    end;

    [Test]
    procedure Create_XmlProcessingInstruction_AsSecondArgument_XmlText()
    var
        Pi: XmlProcessingInstruction;
        Tx2: XmlText;
    begin
        Pi := XmlProcessingInstruction.Create('pi', 'data');
        Tx2 := XmlText.Create('u');
        H.Check(H.Shape(XmlElement.Create('n', Pi, Tx2)), '2|PT|No|<n>' + H.CrLf() + '  <?pi data?>u</n>');
    end;

    [Test]
    procedure Create_XmlAttribute_AsSecondArgument_EmptyString()
    var
        At: XmlAttribute;
    begin
        At := XmlAttribute.Create('k', 'v');
        H.Check(H.Shape(XmlElement.Create('n', At, '')), '0||No|<n k="v"></n>');
    end;

    [Test]
    procedure Create_XmlAttribute_AsSecondArgument_Text()
    var
        At: XmlAttribute;
    begin
        At := XmlAttribute.Create('k', 'v');
        H.Check(H.Shape(XmlElement.Create('n', At, 'x')), '1|T|No|<n k="v">x</n>');
    end;

    [Test]
    procedure Create_XmlAttribute_AsSecondArgument_Element()
    var
        At: XmlAttribute;
        El2: XmlElement;
    begin
        At := XmlAttribute.Create('k', 'v');
        El2 := XmlElement.Create('d');
        H.Check(H.Shape(XmlElement.Create('n', At, El2)), '1|E|No|<n k="v">' + H.CrLf() + '  <d />' + H.CrLf() + '</n>');
    end;

    [Test]
    procedure Create_XmlAttribute_AsSecondArgument_XmlText()
    var
        At: XmlAttribute;
        Tx2: XmlText;
    begin
        At := XmlAttribute.Create('k', 'v');
        Tx2 := XmlText.Create('u');
        H.Check(H.Shape(XmlElement.Create('n', At, Tx2)), '1|T|No|<n k="v">u</n>');
    end;

    [Test]
    procedure Create_XmlNodeOfElement_AsSecondArgument_EmptyString()
    var
        Nd: XmlNode;
        El: XmlElement;
    begin
        El := XmlElement.Create('c');
        Nd := El.AsXmlNode();
        H.Check(H.Shape(XmlElement.Create('n', Nd, '')), '1|E|No|<n>' + H.CrLf() + '  <c />' + H.CrLf() + '</n>');
    end;

    [Test]
    procedure Create_XmlNodeOfElement_AsSecondArgument_Text()
    var
        Nd: XmlNode;
        El: XmlElement;
    begin
        El := XmlElement.Create('c');
        Nd := El.AsXmlNode();
        H.Check(H.Shape(XmlElement.Create('n', Nd, 'x')), '2|ET|No|<n>' + H.CrLf() + '  <c />x</n>');
    end;

    [Test]
    procedure Create_XmlNodeOfElement_AsSecondArgument_Element()
    var
        Nd: XmlNode;
        El: XmlElement;
        El2: XmlElement;
    begin
        El := XmlElement.Create('c');
        Nd := El.AsXmlNode();
        El2 := XmlElement.Create('d');
        H.Check(H.Shape(XmlElement.Create('n', Nd, El2)), '2|EE|No|<n>' + H.CrLf() + '  <c />' + H.CrLf() + '  <d />' + H.CrLf() + '</n>');
    end;

    [Test]
    procedure Create_XmlNodeOfElement_AsSecondArgument_XmlText()
    var
        Nd: XmlNode;
        El: XmlElement;
        Tx2: XmlText;
    begin
        El := XmlElement.Create('c');
        Nd := El.AsXmlNode();
        Tx2 := XmlText.Create('u');
        H.Check(H.Shape(XmlElement.Create('n', Nd, Tx2)), '2|ET|No|<n>' + H.CrLf() + '  <c />u</n>');
    end;

    [Test]
    procedure Create_XmlText_ThenTwoTexts_AreContent()
    var
        Tx: XmlText;
    begin
        Tx := XmlText.Create('t');
        H.Check(H.Shape(XmlElement.Create('n', Tx, 'urn:x', 'y')), '1|T|No|<n>turn:xy</n>');
    end;

    [Test]
    procedure Create_ElementThenAttribute_StaysRefused()
    var
        El: XmlElement;
        At: XmlAttribute;
    begin
        El := XmlElement.Create('c');
        At := XmlAttribute.Create('k', 'v');
        H.Check(Format(H.Shape(XmlElement.Create('n', El, At)) <> ''), 'Yes');
    end;

    [Test]
    procedure Create_NodeListAsSecondArgument_StaysRefused()
    var
        El: XmlElement;
        Nl: XmlNodeList;
    begin
        El := XmlElement.Create('d');
        Nl := El.GetChildNodes();
        H.Check(H.Shape(XmlElement.Create('n', Nl)), '0||Yes|<n />');
    end;

    [Test]
    procedure Create_XmlNodeOfAttributeAsSecondArgument_StaysRefused()
    var
        Nd: XmlNode;
        At: XmlAttribute;
    begin
        At := XmlAttribute.Create('k', 'v');
        Nd := At.AsXmlNode();
        H.Check(Format(H.Shape(XmlElement.Create('n', Nd)) <> ''), 'Yes');
    end;

    [Test]
    procedure Create_XmlText_ThenText_TheVariableHoldsTheText()
    var
        Tx: XmlText;
    begin
        Tx := XmlText.Create('t');
        XmlElement.Create('n', Tx, 'x');
        H.Check(Tx.Value, 'tx');
    end;

    [Test]
    procedure Create_XmlText_ThenXmlText_TheVariableStaysAlone()
    var
        Tx: XmlText;
        Tx2: XmlText;
    begin
        Tx := XmlText.Create('t');
        Tx2 := XmlText.Create('u');
        XmlElement.Create('n', Tx, Tx2);
        H.Check(Tx.Value, 't');
    end;

    [Test]
    procedure Create_XmlTextWithParent_ThenText_StaysRefused()
    var
        Tx: XmlText;
        P: XmlElement;
    begin
        Tx := XmlText.Create('t');
        P := XmlElement.Create('p');
        P.Add(Tx);
        H.Check(Format(H.Shape(XmlElement.Create('n', Tx, 'x')) <> ''), 'Yes');
    end;

    [Test]
    procedure Create_XmlText_ThenTextThenElement_StaysRefused()
    var
        Tx: XmlText;
    begin
        Tx := XmlText.Create('t');
        H.Check(Format(H.Shape(XmlElement.Create('n', Tx, 'x', XmlElement.Create('d'))) <> ''), 'Yes');
    end;
}

codeunit 50800 "NXE Review2 Create Alone"
{
    // A node as the only content: main answers it (no refused step before it in this codeunit, so no flag on main).
    Subtype = Test;

    var
        H: Codeunit "NXE Helpers";

    [Test]
    procedure Create_XmlText_AsSecondArgument_Alone()
    var
        Tx: XmlText;
    begin
        Tx := XmlText.Create('t');
        H.Check(H.Shape(XmlElement.Create('n', Tx)), '1|T|No|<n>t</n>');
    end;

    [Test]
    procedure Create_XmlElement_AsSecondArgument_Alone()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('c');
        H.Check(H.Shape(XmlElement.Create('n', El)), '1|E|No|<n>' + H.CrLf() + '  <c />' + H.CrLf() + '</n>');
    end;

    [Test]
    procedure Create_XmlComment_AsSecondArgument_Alone()
    var
        Cm: XmlComment;
    begin
        Cm := XmlComment.Create('cm');
        H.Check(H.Shape(XmlElement.Create('n', Cm)), '1|C|No|<n>' + H.CrLf() + '  <!--cm-->' + H.CrLf() + '</n>');
    end;

    [Test]
    procedure Create_XmlCData_AsSecondArgument_Alone()
    var
        Cd: XmlCData;
    begin
        Cd := XmlCData.Create('cd');
        H.Check(H.Shape(XmlElement.Create('n', Cd)), '1|D|No|<n><![CDATA[cd]]></n>');
    end;

    [Test]
    procedure Create_XmlProcessingInstruction_AsSecondArgument_Alone()
    var
        Pi: XmlProcessingInstruction;
    begin
        Pi := XmlProcessingInstruction.Create('pi', 'data');
        H.Check(H.Shape(XmlElement.Create('n', Pi)), '1|P|No|<n>' + H.CrLf() + '  <?pi data?>' + H.CrLf() + '</n>');
    end;

    [Test]
    procedure Create_XmlAttribute_AsSecondArgument_Alone()
    var
        At: XmlAttribute;
    begin
        At := XmlAttribute.Create('k', 'v');
        H.Check(H.Shape(XmlElement.Create('n', At)), '0||Yes|<n k="v" />');
    end;

    [Test]
    procedure Create_XmlNodeOfElement_AsSecondArgument_Alone()
    var
        Nd: XmlNode;
        El: XmlElement;
    begin
        El := XmlElement.Create('c');
        Nd := El.AsXmlNode();
        H.Check(H.Shape(XmlElement.Create('n', Nd)), '1|E|No|<n>' + H.CrLf() + '  <c />' + H.CrLf() + '</n>');
    end;
}
