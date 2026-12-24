codeunit 50103 "NB XP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Each test imports one document inside Codeunit.Run after one committed row and compares the outcome, the rows after it and
    // the trigger trace.
    local procedure Verify(PortId: Integer; Doc: Text; Expected: Text)
    var
        Item: Record "NB XP Item";
        Unique: Record "NB XP Unique";
        UniqueBlob: Record "NB XP Unique Blob";
        Log: Codeunit "NB XP Log";
        Outcome: Text;
        Separator: Text;
    begin
        Item.DeleteAll();
        Item.Code := 'S0';
        Item.Insert();
        Unique.DeleteAll();
        Unique.Code := 'S0';
        Unique.Name := 's';
        Unique.Insert();
        UniqueBlob.DeleteAll();
        UniqueBlob.Code := 'S0';
        UniqueBlob.Name := 's';
        UniqueBlob.Insert();
        Commit();
        Log.Setup(PortId, Doc);
        ClearLastError();
        if Codeunit.Run(Codeunit::"NB XP Runner") then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorText() + '|' + GetLastErrorCode();
        Outcome += ' ## ';
        if Item.FindSet() then
            repeat
                Outcome += Separator + Item.Code + '=' + Item.Name + ':' + Format(Item.Qty);
                Separator := ';';
            until Item.Next() = 0;
        Outcome += ' ## ' + Log.Dump();
        if Outcome <> Expected then
            Error('%1', Outcome);
    end;

    // The error alone: main's error, but the triggers of the rows before it have run, which main does not do.
    local procedure VerifyError(PortId: Integer; Doc: Text; Expected: Text)
    var
        Log: Codeunit "NB XP Log";
    begin
        Log.Setup(PortId, Doc);
        ClearLastError();
        if Codeunit.Run(Codeunit::"NB XP Runner") then;
        if GetLastErrorText() <> Expected then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure Broken_EndOfFile_AfterThreeRows()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n</p:Name><p:Qty>3</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 237.|XmlPortImport:Xml ## S0=:0 ## Pre,Init,Before R1,After R1,Init,Before R2,After R2,Init,Before R3,After R3,');
    end;

    [Test]
    procedure Broken_EndOfFile_InRow_AfterFirstField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X</p:Code>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Item, p:Items. Line 1, position 123.|XmlPortImport:Xml ## S0=:0 ## Pre,Init,Before R1,After R1,Init,');
    end;

    [Test]
    procedure Broken_RootEndTag_AfterRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item></p:Other>',
            'The ''p:Items'' start tag on line 1 position 2 does not match the end tag of ''p:Other''. Line 1, position 99.|XmlPortImport:Xml ## S0=:0 ## Pre,Init,Before R1,After R1,');
    end;

    [Test]
    procedure Broken_UndeclaredPrefix_AfterRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><q:Item><q:Code>X</q:Code><q:Name>n</q:Name><q:Qty>1</q:Qty></q:Item></p:Items>',
            '''q'' is an undeclared prefix. Line 1, position 98.|XmlPortImport:Xml ## S0=:0 ## Pre,Init,Before R1,After R1,');
    end;

    [Test]
    procedure Broken_EarlierRowBadValue()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item>',
            'The value "abc" can''t be evaluated into type Integer.|Evaluate ## S0=:0 ## Pre,Init,');
    end;

    [Test]
    procedure Broken_EarlierRowDuplicateKey()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 237.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_WithXmlDeclaration()
    begin
        Verify(50110, '<?xml version="1.0"?><p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 118.|XmlPortImport:Xml ## S0=:0 ## Pre,Init,Before R1,After R1,');
    end;

    [Test]
    procedure Broken_BreakInTrigger()
    begin
        Verify(50114, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n</p:Name><p:Qty>3</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 237.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_QuitInTrigger()
    begin
        Verify(50115, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n</p:Name><p:Qty>3</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 237.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_SkipInTrigger()
    begin
        Verify(50119, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n</p:Name><p:Qty>3</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 237.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_CommentBetweenRows()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><!--c-->',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 105.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_ProcessingInstructionBetweenRows()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><?t c?>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 104.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_CDataInField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code><![CDATA[R1]]></p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 109.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_CommentBeforeRoot()
    begin
        Verify(50110, '<!--c--><p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 105.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_EndOfFile_NoRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 27.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_EndOfFile_InFirstRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>X</p:Code>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Item, p:Items. Line 1, position 53.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_EndOfFile_InRow_NoField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Item, p:Items. Line 1, position 105.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_EndOfFile_InRow_AfterSecondField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X</p:Code><p:Name>n</p:Name>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Item, p:Items. Line 1, position 141.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_EndOfFile_InFieldText()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X',
            'Unexpected end of file has occurred. The following elements are not closed: p:Code, p:Item, p:Items. Line 1, position 114.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_RowEndTag()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X</p:Code></p:Other></p:Items>',
            'The ''p:Item'' start tag on line 1 position 98 does not match the end tag of ''p:Other''. Line 1, position 125.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_UndeclaredPrefix_InRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X</p:Code><q:Name>n</q:Name></p:Item></p:Items>',
            '''q'' is an undeclared prefix. Line 1, position 124.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_UndeclaredPrefix_FirstRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><q:Item><q:Code>X</q:Code><q:Name>n</q:Name><q:Qty>1</q:Qty></q:Item></p:Items>',
            '''q'' is an undeclared prefix. Line 1, position 28.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_WhiteSpaceBetweenRows()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''> <p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item> ',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 99.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_EarlierRowIncomplete()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>X</p:Code></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 132.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_AttributeOnRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item foo=''x''><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 175.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_LaxPort()
    begin
        Verify(50111, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 167.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_TwoPrefixPort()
    begin
        Verify(50112, '<p:Items xmlns:p=''urn:xp'' xmlns:q=''urn:xq''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><q:Qty>1</q:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 114.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_AttributePort()
    begin
        Verify(50113, '<p:Items xmlns:p=''urn:xp''><p:Item Code=''R1''><p:Name>n</p:Name></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 72.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_FieldsOnlyPort()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp''><Item><p:Code>R1</p:Code><p:Name>n</p:Name></Item>',
            'Unexpected end of file has occurred. The following elements are not closed: Items. Line 1, position 75.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_OneFieldPort_EndOfFileInRow()
    begin
        Verify(50118, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code></p:Item><p:Item><p:Code>X</p:Code>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Item, p:Items. Line 1, position 89.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_AfterRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'Imported XML cannot validate with the schema: The ''foo'' attribute is not declared.|XmlPortInvalidXml ## S0=:0 ## Pre,Init,Before R1,After R1,Init,');
    end;

    [Test]
    procedure Field_Element_AfterRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code><p:Foo/></p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'Imported XML cannot validate with the schema: The element ''urn:xp:Code'' cannot contain child element ''urn:xp:Foo'' because the parent element''s content model is text only.|XmlPortInvalidXml ## S0=:0 ## Pre,Init,Before R1,After R1,Init,');
    end;

    [Test]
    procedure Field_Attribute_FirstFieldOptional()
    begin
        Verify(50116, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'Imported XML cannot validate with the schema: The ''foo'' attribute is not declared.|XmlPortInvalidXml ## S0=:0 ## Pre,Init,');
    end;

    [Test]
    procedure Field_Attribute_SecondField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>X</p:Code><p:Name foo=''x''>n</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_Prefixed()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code p:foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_Two()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code foo=''x'' bar=''y''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_EmptyField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code foo=''x''/><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_OtherName()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Foo foo=''x''>X</p:Foo><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Element_SecondField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>X</p:Code><p:Name><p:Foo/></p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Element_BesideText()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>X<p:Foo/></p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Element_NotEmpty()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code><p:Foo>y</p:Foo></p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Element_NoNamespace()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code><Foo/></p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_LaxPort()
    begin
        Verify(50111, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_TwoPrefixPort()
    begin
        Verify(50112, '<p:Items xmlns:p=''urn:xp'' xmlns:q=''urn:xq''><p:Item><p:Code foo=''x''>X</p:Code><p:Name>n</p:Name><q:Qty>1</q:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure EmptyRow_SelfClosed_AfterRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item/></p:Items>',
            'Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## S0=:0 ## Pre,Init,Before R1,After R1,');
    end;

    [Test]
    procedure EmptyRow_StartAndEndTag()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item></p:Item></p:Items>',
            'Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## S0=:0 ## Pre,Init,');
    end;

    [Test]
    procedure EmptyRow_FirstFieldOptional()
    begin
        Verify(50116, '<p:Items xmlns:p=''urn:xp''><p:Item/></p:Items>',
            'Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Code, Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## S0=:0 ## Pre,Init,');
    end;

    [Test]
    procedure EmptyRow_LaxPort()
    begin
        Verify(50111, '<p:Items xmlns:p=''urn:xp''><p:Item/></p:Items>',
            'Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Code'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## S0=:0 ## Pre,Init,');
    end;

    [Test]
    procedure EmptyRow_TwoPrefixPort()
    begin
        Verify(50112, '<p:Items xmlns:p=''urn:xp'' xmlns:q=''urn:xq''><p:Item/></p:Items>',
            'Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## S0=:0 ## Pre,Init,');
    end;

    [Test]
    procedure EmptyRow_AttributePort()
    begin
        Verify(50113, '<p:Items xmlns:p=''urn:xp''><p:Item/></p:Items>',
            'Imported XML cannot validate with the schema: The required attribute ''Code'' is missing.|XmlPortInvalidXml ## S0=:0 ## Pre,Init,');
    end;

    [Test]
    procedure FieldsOnly_RootInPortPrefix()
    begin
        Verify(50117, '<p:Items xmlns:p=''urn:xp''><Item><p:Code>R1</p:Code><p:Name>n</p:Name></Item></p:Items>',
            'Imported XML cannot validate with the schema: The ''urn:xp:Items'' element is not declared.|XmlPortInvalidXml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure FieldsOnly_RootInOtherPrefix()
    begin
        Verify(50117, '<x:Items xmlns:p=''urn:xp'' xmlns:x=''urn:xp''><Item><p:Code>R1</p:Code><p:Name>n</p:Name></Item></x:Items>',
            'The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure FieldsOnly_RootByDefault()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp'' xmlns=''urn:xp''><Item><p:Code>R1</p:Code><p:Name>n</p:Name></Item></Items>',
            'The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure FieldsOnly_FieldRebindsPrefix()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp''><Item><p:Code xmlns:p=''urn:other''>R1</p:Code><p:Name>n</p:Name></Item></Items>',
            'ok ## R1=n:0;S0=:0 ## Pre,Before R1,After R1,Post,');
    end;

    [Test]
    procedure Empty_StrictPort()
    begin
        Verify(50110, '',
            'Cannot import the specified XML document because the file is empty.|XmlPortData ## S0=:0 ## ');
    end;

    [Test]
    procedure Empty_LaxPort()
    begin
        Verify(50111, '',
            'Cannot import the specified XML document because the file is empty.|XmlPortData ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Empty_TwoPrefixPort()
    begin
        Verify(50112, '',
            'Cannot import the specified XML document because the file is empty.|XmlPortData ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Empty_AttributePort()
    begin
        Verify(50113, '',
            'Cannot import the specified XML document because the file is empty.|XmlPortData ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Empty_FieldsOnlyPort()
    begin
        Verify(50117, '',
            'Cannot import the specified XML document because the file is empty.|XmlPortData ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_PortHandedToCodeunit()
    begin
        Verify(50123, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 237.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_DuplicateKey_LastRow()
    begin
        Verify(50124, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 167.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_DuplicateKey_OtherCase_LastRow()
    begin
        Verify(50124, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>r1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 167.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_DuplicateKey_ThenGoodRow()
    begin
        Verify(50124, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 237.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_KeyAlreadyStored()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>S0</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 97.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_PlainTable_NewKeys()
    begin
        Verify(50124, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 167.|XmlPortImport:Xml ## S0=:0 ## Pre,Init,Before R1,After R1,Init,Before R2,After R2,');
    end;

    [Test]
    procedure Field_Attribute_BreakInInitTrigger()
    begin
        Verify(50120, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Element_BreakInInitTrigger()
    begin
        Verify(50120, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code><p:Foo/></p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_AfterBreakInBeforeInsert()
    begin
        Verify(50114, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_LaterRowAfterBreak()
    begin
        Verify(50114, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_AfterQuitInAfterInsert()
    begin
        Verify(50121, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_AfterQuitInBeforeInsert()
    begin
        Verify(50115, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_AfterSkip()
    begin
        Verify(50119, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_AfterDuplicateKey()
    begin
        Verify(50124, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure FieldsOnly_Rebind_AfterBreak()
    begin
        Verify(50122, '<Items xmlns:p=''urn:xp''><Item><p:Code>R1</p:Code><p:Name>n</p:Name></Item><Item xmlns:p=''urn:other''><p:Code>X</p:Code><p:Name>n</p:Name></Item></Items>',
            'ok ## S0=:0 ## Pre,Before R1,Post,');
    end;

    [Test]
    procedure Broken_DateOutOfRange_LastRow()
    begin
        Verify(50125, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Due>1753-06-15</p:Due></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 106.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_DateOutOfRange_ThenGoodRow()
    begin
        Verify(50125, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Due>1753-06-15</p:Due></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Due>2026-01-02</p:Due></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 185.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_DatePort_GoodDate()
    begin
        Verify(50125, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Due>2026-01-02</p:Due></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 106.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_AfterDateOutOfRange()
    begin
        Verify(50125, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Due>1753-06-15</p:Due></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Due>2026-01-02</p:Due></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_AfterRowsWithoutKey()
    begin
        Verify(50116, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_UniqueKey_NoBlob_LastRow()
    begin
        Verify(50126, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 167.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_UniqueKey_NoBlob_LastRow()
    begin
        Verify(50126, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_UniqueKey_NoBlob_EarlierRow()
    begin
        Verify(50126, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>c</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 237.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_UniqueKey_NoBlob_EarlierRow()
    begin
        Verify(50126, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>c</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_UniqueKey_NoBlob_StoredRow()
    begin
        Verify(50126, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>s</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 97.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_UniqueKey_NoBlob_StoredRow()
    begin
        Verify(50126, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>s</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_UniqueKey_Blob_LastRow()
    begin
        Verify(50127, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 167.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_UniqueKey_Blob_LastRow()
    begin
        Verify(50127, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_UniqueKey_Blob_EarlierRow()
    begin
        Verify(50127, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>c</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 237.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_UniqueKey_Blob_EarlierRow()
    begin
        Verify(50127, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>c</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_UniqueKey_Blob_StoredRow()
    begin
        Verify(50127, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>s</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 97.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_UniqueKey_Blob_StoredRow()
    begin
        Verify(50127, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>s</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Broken_TriggerRepeatsKey_LastRow_ErrorOnly()
    begin
        VerifyError(50128, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>b</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 167.');
    end;

    [Test]
    procedure Broken_TriggerRepeatsKey_ThenGoodRow_ErrorOnly()
    begin
        VerifyError(50128, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>b</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>c</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 237.');
    end;

    [Test]
    procedure Field_Attribute_TriggerRepeatsKey_ErrorOnly()
    begin
        VerifyError(50128, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>b</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.');
    end;

    [Test]
    procedure Broken_NameCut_InRow_AfterFirstField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X</p:Code><p:Na',
            'Unexpected end of file while parsing Name has occurred. Line 1, position 128.|XmlPortImport:Xml ## S0=:0 ## Pre,Init,Before R1,After R1,Init,');
    end;

    [Test]
    procedure FieldsOnly_RowRebindsPrefix_AfterRow()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp''><Item><p:Code>R1</p:Code><p:Name>n</p:Name></Item><Item xmlns:p=''urn:other''><p:Code>X</p:Code><p:Name>n</p:Name></Item></Items>',
            'Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:other''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## S0=:0 ## Pre,Before R1,After R1,');
    end;

    [Test]
    procedure FieldsOnly_Rebind_NoField_SelfClosed()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp''><Item xmlns:p=''urn:other''/></Items>',
            'refused: XmlPort import of an attribute xmlns:p the schema does not have (error not pinned)');
    end;

    [Test]
    procedure FieldsOnly_Rebind_NoField_EndTag()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp''><Item xmlns:p=''urn:other''></Item></Items>',
            'refused: XmlPort import of an attribute xmlns:p the schema does not have (error not pinned)');
    end;

    [Test]
    procedure FieldsOnly_Rebind_NoField_AfterRow()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp''><Item><p:Code>R1</p:Code><p:Name>n</p:Name></Item><Item xmlns:p=''urn:other''/></Items>',
            'refused: XmlPort import of an attribute xmlns:p the schema does not have (error not pinned)');
    end;

    [Test]
    procedure FieldsOnly_Rebind_OnlyText()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp''><Item xmlns:p=''urn:other''>x</Item></Items>',
            'refused: XmlPort import of an attribute xmlns:p the schema does not have (error not pinned)');
    end;

    [Test]
    procedure FieldsOnly_Rebind_OneField()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp''><Item xmlns:p=''urn:other''><p:Code>X</p:Code></Item></Items>',
            'refused: XmlPort import of an attribute xmlns:p the schema does not have (error not pinned)');
    end;

    [Test]
    procedure Broken_NameCut_BetweenRows()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:It',
            'refused: XmlPort import of a malformed document whose error text is not pinned');
    end;

    [Test]
    procedure Broken_NameCut_WithoutPrefix()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X</p:Code><Na',
            'refused: XmlPort import of a malformed document whose error text is not pinned');
    end;

    [Test]
    procedure Broken_EndTagCut()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item></p:Ite',
            'refused: XmlPort import of a malformed document whose error text is not pinned');
    end;

    [Test]
    procedure FieldsOnly_RowRebindsPrefix_PlainField()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp''><Item xmlns:p=''urn:other''><p:Code>X</p:Code><Name>n</Name></Item></Items>',
            'refused: XmlPort import of an attribute xmlns:p the schema does not have (error not pinned)');
    end;

    [Test]
    procedure FieldsOnly_Rebind_TriggerRepeatsKey()
    begin
        Verify(50129, '<Items xmlns:p=''urn:xp''><Item><p:Code>R1</p:Code><p:Name>n</p:Name></Item><Item><p:Code>R2</p:Code><p:Name>n</p:Name></Item><Item xmlns:p=''urn:other''><p:Code>X</p:Code><p:Name>n</p:Name></Item></Items>',
            'refused: XmlPort import that ended before a row that binds the port''s prefix to another namespace (not pinned)');
    end;

    [Test]
    procedure Broken_RefusedStep()
    begin
        Verify(50130, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>b</p:Name><p:Qty>1</p:Qty></p:Item>',
            'Unexpected end of file has occurred. The following elements are not closed: p:Items. Line 1, position 167.|XmlPortImport:Xml ## S0=:0 ## Pre,');
    end;

    [Test]
    procedure Field_Attribute_RefusedStep()
    begin
        Verify(50130, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>b</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            'The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## S0=:0 ## Pre,');
    end;
}
