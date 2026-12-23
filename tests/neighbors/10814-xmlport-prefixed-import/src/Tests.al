codeunit 50103 "NB XP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Each test imports one document inside Codeunit.Run after one committed row and compares the outcome, the rows after it and
    // the trigger trace.
    local procedure Verify(PortId: Integer; Doc: Text; Expected: Text)
    var
        Item: Record "NB XP Item";
        Log: Codeunit "NB XP Log";
        Outcome: Text;
        Separator: Text;
    begin
        Item.DeleteAll();
        Item.Code := 'S0';
        Item.Insert();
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

    [Test]
    procedure Broken_EndOfFile_AfterThreeRows()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n</p:Name><p:Qty>3</p:Qty></p:Item>',
            '?');
    end;

    [Test]
    procedure Broken_EndOfFile_InRow_AfterFirstField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X</p:Code>',
            '?');
    end;

    [Test]
    procedure Broken_NameCut_InRow_AfterFirstField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X</p:Code><p:Na',
            '?');
    end;

    [Test]
    procedure Broken_RootEndTag_AfterRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item></p:Other>',
            '?');
    end;

    [Test]
    procedure Broken_UndeclaredPrefix_AfterRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><q:Item><q:Code>X</q:Code><q:Name>n</q:Name><q:Qty>1</q:Qty></q:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Broken_EarlierRowBadValue()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item>',
            '?');
    end;

    [Test]
    procedure Broken_EarlierRowDuplicateKey()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item>',
            '?');
    end;

    [Test]
    procedure Broken_WithXmlDeclaration()
    begin
        Verify(50110, '<?xml version="1.0"?><p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item>',
            '?');
    end;

    [Test]
    procedure Broken_BreakInTrigger()
    begin
        Verify(50114, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n</p:Name><p:Qty>3</p:Qty></p:Item>',
            '?');
    end;

    [Test]
    procedure Broken_QuitInTrigger()
    begin
        Verify(50115, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n</p:Name><p:Qty>3</p:Qty></p:Item>',
            '?');
    end;

    [Test]
    procedure Broken_EndOfFile_NoRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''>',
            '?');
    end;

    [Test]
    procedure Broken_EndOfFile_InFirstRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>X</p:Code>',
            '?');
    end;

    [Test]
    procedure Broken_EndOfFile_InRow_NoField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item>',
            '?');
    end;

    [Test]
    procedure Broken_EndOfFile_InRow_AfterSecondField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X</p:Code><p:Name>n</p:Name>',
            '?');
    end;

    [Test]
    procedure Broken_EndOfFile_InFieldText()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X',
            '?');
    end;

    [Test]
    procedure Broken_NameCut_BetweenRows()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:It',
            '?');
    end;

    [Test]
    procedure Broken_NameCut_WithoutPrefix()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X</p:Code><Na',
            '?');
    end;

    [Test]
    procedure Broken_EndTagCut()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item></p:Ite',
            '?');
    end;

    [Test]
    procedure Broken_RowEndTag()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X</p:Code></p:Other></p:Items>',
            '?');
    end;

    [Test]
    procedure Broken_UndeclaredPrefix_InRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>X</p:Code><q:Name>n</q:Name></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Broken_UndeclaredPrefix_FirstRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><q:Item><q:Code>X</q:Code><q:Name>n</q:Name><q:Qty>1</q:Qty></q:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Broken_WhiteSpaceBetweenRows()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''> <p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item> ',
            '?');
    end;

    [Test]
    procedure Broken_EarlierRowIncomplete()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>X</p:Code></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item>',
            '?');
    end;

    [Test]
    procedure Broken_AttributeOnRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item foo=''x''><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item>',
            '?');
    end;

    [Test]
    procedure Broken_LaxPort()
    begin
        Verify(50111, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n</p:Name><p:Qty>2</p:Qty></p:Item>',
            '?');
    end;

    [Test]
    procedure Broken_TwoPrefixPort()
    begin
        Verify(50112, '<p:Items xmlns:p=''urn:xp'' xmlns:q=''urn:xq''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><q:Qty>1</q:Qty></p:Item>',
            '?');
    end;

    [Test]
    procedure Broken_AttributePort()
    begin
        Verify(50113, '<p:Items xmlns:p=''urn:xp''><p:Item Code=''R1''><p:Name>n</p:Name></p:Item>',
            '?');
    end;

    [Test]
    procedure Broken_FieldsOnlyPort()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp''><Item><p:Code>R1</p:Code><p:Name>n</p:Name></Item>',
            '?');
    end;

    [Test]
    procedure Broken_OneFieldPort_EndOfFileInRow()
    begin
        Verify(50118, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code></p:Item><p:Item><p:Code>X</p:Code>',
            '?');
    end;

    [Test]
    procedure Field_Attribute_AfterRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Field_Element_AfterRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code><p:Foo/></p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Field_Attribute_FirstFieldOptional()
    begin
        Verify(50116, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Field_Attribute_SecondField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>X</p:Code><p:Name foo=''x''>n</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Field_Attribute_Prefixed()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code p:foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Field_Attribute_Two()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code foo=''x'' bar=''y''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Field_Attribute_EmptyField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code foo=''x''/><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Field_Attribute_OtherName()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Foo foo=''x''>X</p:Foo><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Field_Element_SecondField()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>X</p:Code><p:Name><p:Foo/></p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Field_Element_BesideText()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>X<p:Foo/></p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Field_Element_NotEmpty()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code><p:Foo>y</p:Foo></p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Field_Element_NoNamespace()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code><Foo/></p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Field_Attribute_LaxPort()
    begin
        Verify(50111, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code foo=''x''>X</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure Field_Attribute_TwoPrefixPort()
    begin
        Verify(50112, '<p:Items xmlns:p=''urn:xp'' xmlns:q=''urn:xq''><p:Item><p:Code foo=''x''>X</p:Code><p:Name>n</p:Name><q:Qty>1</q:Qty></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure EmptyRow_SelfClosed_AfterRow()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item><p:Item/></p:Items>',
            '?');
    end;

    [Test]
    procedure EmptyRow_StartAndEndTag()
    begin
        Verify(50110, '<p:Items xmlns:p=''urn:xp''><p:Item></p:Item></p:Items>',
            '?');
    end;

    [Test]
    procedure EmptyRow_FirstFieldOptional()
    begin
        Verify(50116, '<p:Items xmlns:p=''urn:xp''><p:Item/></p:Items>',
            '?');
    end;

    [Test]
    procedure EmptyRow_LaxPort()
    begin
        Verify(50111, '<p:Items xmlns:p=''urn:xp''><p:Item/></p:Items>',
            '?');
    end;

    [Test]
    procedure EmptyRow_TwoPrefixPort()
    begin
        Verify(50112, '<p:Items xmlns:p=''urn:xp'' xmlns:q=''urn:xq''><p:Item/></p:Items>',
            '?');
    end;

    [Test]
    procedure EmptyRow_AttributePort()
    begin
        Verify(50113, '<p:Items xmlns:p=''urn:xp''><p:Item/></p:Items>',
            '?');
    end;

    [Test]
    procedure FieldsOnly_RowRebindsPrefix_AfterRow()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp''><Item><p:Code>R1</p:Code><p:Name>n</p:Name></Item><Item xmlns:p=''urn:other''><p:Code>X</p:Code><p:Name>n</p:Name></Item></Items>',
            '?');
    end;

    [Test]
    procedure FieldsOnly_RootInPortPrefix()
    begin
        Verify(50117, '<p:Items xmlns:p=''urn:xp''><Item><p:Code>R1</p:Code><p:Name>n</p:Name></Item></p:Items>',
            '?');
    end;

    [Test]
    procedure FieldsOnly_RootInOtherPrefix()
    begin
        Verify(50117, '<x:Items xmlns:p=''urn:xp'' xmlns:x=''urn:xp''><Item><p:Code>R1</p:Code><p:Name>n</p:Name></Item></x:Items>',
            '?');
    end;

    [Test]
    procedure FieldsOnly_RootByDefault()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp'' xmlns=''urn:xp''><Item><p:Code>R1</p:Code><p:Name>n</p:Name></Item></Items>',
            '?');
    end;

    [Test]
    procedure FieldsOnly_FieldRebindsPrefix()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp''><Item><p:Code xmlns:p=''urn:other''>R1</p:Code><p:Name>n</p:Name></Item></Items>',
            '?');
    end;

    [Test]
    procedure FieldsOnly_RowRebindsPrefix_PlainField()
    begin
        Verify(50117, '<Items xmlns:p=''urn:xp''><Item xmlns:p=''urn:other''><p:Code>X</p:Code><Name>n</Name></Item></Items>',
            '?');
    end;

    [Test]
    procedure Empty_StrictPort()
    begin
        Verify(50110, '',
            '?');
    end;

    [Test]
    procedure Empty_LaxPort()
    begin
        Verify(50111, '',
            '?');
    end;

    [Test]
    procedure Empty_TwoPrefixPort()
    begin
        Verify(50112, '',
            '?');
    end;

    [Test]
    procedure Empty_AttributePort()
    begin
        Verify(50113, '',
            '?');
    end;

    [Test]
    procedure Empty_FieldsOnlyPort()
    begin
        Verify(50117, '',
            '?');
    end;
}
