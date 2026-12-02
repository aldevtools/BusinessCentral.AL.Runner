codeunit 50470 "NXP Helper"
{
    procedure Check(PortId: Integer; Doc: Text; Expected: Text)
    var
        Actual: Text;
    begin
        Actual := ImportOutcome(PortId, Doc);
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    procedure ImportOutcome(PortId: Integer; Doc: Text): Text
    var
        Item: Record "NXP Item";
        B: Record "NXP Blob" temporary;
        OS: OutStream;
        InS: InStream;
        Rows: Text;
    begin
        Item.DeleteAll();
        B.Data.CreateOutStream(OS, TextEncoding::UTF8);
        OS.WriteText(Doc);
        B.Data.CreateInStream(InS);
        ClearLastError();
        asserterror begin
            Xmlport.Import(PortId, InS);
            if Item.FindSet() then
                repeat
                    Rows += Item.Code + '=' + Item.Name + ';';
                until Item.Next() = 0;
            Error('imported');
        end;
        if GetLastErrorText() = 'imported' then
            exit('ok:' + Rows);
        exit('error:' + GetLastErrorText() + '|' + GetLastErrorCode());
    end;
}

codeunit 50471 "NXP Repros"
{
    Subtype = Test;

    // the issue's port and document
    [Test]
    procedure AllPrefixed_PrefixedDocument_Imports()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50451, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'ok:Q1=n;');
    end;

    // x for the same uri
    [Test]
    procedure AllPrefixed_OtherPrefixSameUri_NotFound()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50451, '<x:Items xmlns:x=''urn:xp''><x:Item><x:Code>Q1</x:Code><x:Name>n</x:Name></x:Item></x:Items>', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound');
    end;

    // root only prefixed in the document
    [Test]
    procedure AllPrefixed_UnprefixedItem_SchemaError()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50451, '<p:Items xmlns:p=''urn:xp''><Item><Code>Q1</Code><Name>n</Name></Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml');
    end;

    // no namespace
    [Test]
    procedure AllPrefixed_NoNamespace_NotFound()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50451, '<Items><Item><Code>Q1</Code><Name>n</Name></Item></Items>', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound');
    end;

    // table element only
    [Test]
    procedure TableOnly_PrefixedDocument_EmptyPrefixError()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50457, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;

    // root text element only
    [Test]
    procedure RootOnly_PlainDocument_EmptyPrefixError()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50463, '<Items><Item><Code>Q1</Code><Name>n</Name></Item></Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;

    // fields only, root in urn:xp
    [Test]
    procedure FieldsOnly_PrefixedRoot_NotDeclared()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50458, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Items'' element is not declared.|XmlPortInvalidXml');
    end;

    // fields only, item prefixed
    [Test]
    procedure FieldsOnly_PrefixedItem_InNamespace()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50458, '<Items xmlns:p=''urn:xp''><p:Item><Code>Q1</Code><Name>n</Name></p:Item></Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' has invalid child element ''Item'' in namespace ''urn:xp''. List of possible elements expected: ''Item''.|XmlPortInvalidXml');
    end;

    // The reporter's repro: instance form, SetSource then Import.
    [Test]
    procedure Issue10045_InstanceForm_Imports()
    var
        Item: Record "NXP Item";
        B: Record "NXP Blob" temporary;
        Xp: XmlPort "NXP All";
        OS: OutStream;
        InS: InStream;
    begin
        Item.DeleteAll();
        B.Data.CreateOutStream(OS);
        OS.WriteText('<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>');
        B.Data.CreateInStream(InS);
        Xp.SetSource(InS);
        Xp.Import();
        Item.FindFirst();
        if (Item.Count() <> 1) or (Item.Code <> 'Q1') or (Item.Name <> 'n') then
            Error('count=%1 code=%2 name=%3', Item.Count(), Item.Code, Item.Name);
    end;
}

codeunit 50472 "NXP MainKept"
{
    Subtype = Test;

    // fields only, p bound to another uri: main's answer
    [Test]
    procedure FieldsOnly_OtherUri_NotFound()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50458, '<p:Items xmlns:p=''urn:other''><p:Item><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound');
    end;

    // fields only, the document it reads: main's answer
    [Test]
    procedure FieldsOnly_FieldsPrefixed_Imports()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50458, '<Items xmlns:p=''urn:xp''><Item><p:Code>Q1</p:Code><p:Name>n</p:Name></Item></Items>', 'ok:Q1=n;');
    end;

    // root, table and one field prefixed: main's empty-prefix rule
    [Test]
    procedure RootTableOneField_EmptyPrefixError()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50459, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;

    // one field of two prefixed: not the measured layout
    [Test]
    procedure OneFieldOfTwo_PrefixedField_Imports()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50460, '<Items xmlns:p=''urn:xp''><Item><p:Code>Q1</p:Code><Name>n</Name></Item></Items>', 'ok:Q1=n;');
    end;

    // root only with three fields: outside the measured layouts, main keeps its answer
    [Test]
    procedure RootOnlyThreeFields()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50461, '<Items><Item><Code>Q1</Code><Name>n</Name><Extra>e</Extra></Item></Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;
}

codeunit 50473 "NXP Unmeasured"
{
    Subtype = Test;

    // three field elements
    [Test]
    procedure AllThreeFields()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50452, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>Q1</p:Code><p:Name>n</p:Name><p:Extra>e</p:Extra></p:Item></p:Items>', 'ok:Q1=n;');
    end;

    // a trigger on the table element
    [Test]
    procedure AllTrigger()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50453, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'ok:Q1=n;');
    end;

    // UseLax
    [Test]
    procedure AllLax()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50454, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'ok:Q1=n;');
    end;

    // MinOccurs on a field element
    [Test]
    procedure AllMinOccurs()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50455, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'ok:Q1=n;');
    end;

    // two namespaces, every element prefixed
    [Test]
    procedure TwoNamespaces()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50456, '<p:Items xmlns:p=''urn:xp'' xmlns:q=''urn:xq''><q:Item><q:Code>Q1</q:Code><p:Name>n</p:Name></q:Item></p:Items>', 'error:The ''urn:xp:Name'' element is not declared.|XmlPortImport:XmlSchema');
    end;

    // XmlName on the table element
    [Test]
    procedure AllXmlName()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50462, '<p:Items xmlns:p=''urn:xp''><p:Row><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Row></p:Items>', 'ok:Q1=n;');
    end;

    // a prefixed child of another name
    [Test]
    procedure AllPrefixed_PrefixedWrongChild()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50451, '<p:Items xmlns:p=''urn:xp''><p:Bad/></p:Items>', 'error:');
    end;

    // a missing field element
    [Test]
    procedure AllPrefixed_IncompleteItem()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50451, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>Q1</p:Code></p:Item></p:Items>', 'error:');
    end;

    // an element that declares a default namespace
    [Test]
    procedure AllPrefixed_DefaultNamespaceInside()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50451, '<p:Items xmlns:p=''urn:xp''><Item xmlns=''urn:z''/></p:Items>', 'error:');
    end;

    // a root of another name
    [Test]
    procedure AllPrefixed_OtherRootName()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50451, '<p:Other xmlns:p=''urn:xp''/>', 'error:');
    end;

    // a namespace the port does not declare
    [Test]
    procedure AllPrefixed_ExtraDeclaration()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50451, '<p:Items xmlns:p=''urn:xp'' xmlns:z=''urn:z''><p:Item><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'ok:Q1=n;');
    end;
}

