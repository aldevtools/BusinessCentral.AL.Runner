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

    procedure CheckCounted(PortId: Integer; Doc: Text; Expected: Text; Inserts: Integer)
    var
        Counter: Codeunit "NXP Insert Counter";
        Actual: Text;
    begin
        Counter.Reset();
        Actual := ImportOutcome(PortId, Doc);
        if (Actual <> Expected) or (Counter.Count() <> Inserts) then
            Error('expected [%1] inserts=%2 but was [%3] inserts=%4', Expected, Inserts, Actual, Counter.Count());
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

    // a root of another name
    [Test]
    procedure AllPrefixed_OtherRootName()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50451, '<p:Other xmlns:p=''urn:xp''/>', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml');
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

codeunit 50474 "NXP Rows"
{
    Subtype = Test;

    // a good row, then p:Bad under the root (inserts counted)
    [Test]
    procedure GoodRow_ThenPrefixedWrongChild()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.CheckCounted(50451, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Bad/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Bad'' in namespace ''urn:xp''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml', 1);
    end;

    // a good row, then a row with Code only (inserts counted)
    [Test]
    procedure GoodRow_ThenIncompleteRow()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.CheckCounted(50451, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>Q2</p:Code></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml', 1);
    end;

    // a good row, then an item with default namespace urn:z (inserts counted)
    [Test]
    procedure GoodRow_ThenDefaultNamespaceRow()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.CheckCounted(50451, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><Item xmlns=''urn:z''/></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml', 1);
    end;

    // a good row, then an unprefixed row (inserts counted)
    [Test]
    procedure GoodRow_ThenUnprefixedRow()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.CheckCounted(50451, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><Item><Code>Q2</Code><Name>b</Name></Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml', 1);
    end;

    // one row, a Code of 26 characters (inserts counted)
    [Test]
    procedure OneRow_OverlongCode()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.CheckCounted(50451, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>ABCDEFGHIJKLMNOPQRSTUVWXYZ</p:Code><p:Name>b</p:Name></p:Item></p:Items>', 'error:The length of the string is 26, but it must be less than or equal to 20 characters. Value: ABCDEFGHIJKLMNOPQRSTUVWXYZ|StringLengthExceeded', 0);
    end;

    // an unknown attribute on a row (inserts counted)
    [Test]
    procedure Row_UnknownAttribute()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.CheckCounted(50451, '<p:Items xmlns:p=''urn:xp''><p:Item foo=''x''><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The ''foo'' attribute is not declared.|XmlPortInvalidXml', 0);
    end;

    // a row that binds p to urn:xp again (inserts counted)
    [Test]
    procedure Row_RedeclaresSameUri()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.CheckCounted(50451, '<p:Items xmlns:p=''urn:xp''><p:Item xmlns:p=''urn:xp''><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'ok:Q1=n;', 1);
    end;

    // a row that binds p to urn:other (inserts counted)
    [Test]
    procedure Row_RedeclaresOtherUri()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.CheckCounted(50451, '<p:Items xmlns:p=''urn:xp''><p:Item xmlns:p=''urn:other''><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:other''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml', 0);
    end;

    // an attribute prefixed into the port's namespace on a row (inserts counted)
    [Test]
    procedure Row_PrefixedAttribute()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.CheckCounted(50451, '<p:Items xmlns:p=''urn:xp''><p:Item p:foo=''x''><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The ''urn:xp:foo'' attribute is not declared.|XmlPortInvalidXml', 0);
    end;

    // an unknown attribute on a field element (inserts counted)
    [Test]
    procedure Field_UnknownAttribute()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.CheckCounted(50451, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code foo=''x''>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The ''foo'' attribute is not declared.|XmlPortInvalidXml', 0);
    end;
}

codeunit 50475 "NXP Rows MainKept"
{
    Subtype = Test;

    // a prefixed attribute on the root: unmeasured, main's empty-prefix error
    [Test]
    procedure Root_PrefixedAttribute_KeepsMain()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.CheckCounted(50451, '<p:Items p:foo=''x'' xmlns:p=''urn:xp''><p:Item><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess', 0);
    end;

    // a prefixed attribute on a field element: unmeasured, main's empty-prefix error
    [Test]
    procedure Field_PrefixedAttribute_KeepsMain()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.CheckCounted(50451, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code p:foo=''x''>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess', 0);
    end;

    // an attribute prefixed into a namespace the port lacks: unmeasured, main's empty-prefix error
    [Test]
    procedure Row_ForeignPrefixedAttribute_KeepsMain()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.CheckCounted(50451, '<p:Items xmlns:p=''urn:xp''><p:Item xmlns:z=''urn:z'' z:foo=''x''><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess', 0);
    end;
}

codeunit 50476 "NXP Lax"
{
    Subtype = Test;

    // UseLax, every element x bound to the port's uri
    [Test]
    procedure Lax_OtherPrefixSameUri_Imports()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50454, '<x:Items xmlns:x=''urn:xp''><x:Item><x:Code>Q1</x:Code><x:Name>n</x:Name></x:Item></x:Items>', 'ok:Q1=n;');
    end;

    // UseLax, every element in the port's uri by default
    [Test]
    procedure Lax_DefaultNamespace_Imports()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50454, '<Items xmlns=''urn:xp''><Item><Code>Q1</Code><Name>n</Name></Item></Items>', 'ok:Q1=n;');
    end;

    // UseLax, every element in no namespace
    [Test]
    procedure Lax_NoNamespace_Imports()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50454, '<Items><Item><Code>Q1</Code><Name>n</Name></Item></Items>', 'ok:Q1=n;');
    end;

    // UseLax, two rows in no namespace
    [Test]
    procedure Lax_NoNamespace_TwoRows_Imports()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50454, '<Items><Item><Code>Q1</Code><Name>n</Name></Item><Item><Code>Q2</Code><Name>m</Name></Item></Items>', 'ok:Q1=n;Q2=m;');
    end;

    // UseLax, no namespace, an extra child: unmeasured, main's empty-prefix error
    [Test]
    procedure Lax_NoNamespace_ExtraChild_KeepsMain()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50454, '<Items><Item><Code>Q1</Code><Extra>e</Extra><Name>n</Name></Item></Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;

    // UseLax, no namespace, an attribute on a row: unmeasured, main's empty-prefix error
    [Test]
    procedure Lax_NoNamespace_Attribute_KeepsMain()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50454, '<Items><Item foo=''x''><Code>Q1</Code><Name>n</Name></Item></Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;

    // UseLax, every element in another uri by default: unmeasured, main's empty-prefix error
    [Test]
    procedure Lax_DefaultOtherUri_KeepsMain()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50454, '<Items xmlns=''urn:other''><Item><Code>Q1</Code><Name>n</Name></Item></Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;

    // UseLax, root in the port's uri by x, rows in none: unmeasured, main's empty-prefix error
    [Test]
    procedure Lax_MixedNamespaces_KeepsMain()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50454, '<x:Items xmlns:x=''urn:xp''><Item><Code>Q1</Code><Name>n</Name></Item></x:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;
}

codeunit 50477 "NXP Fields Only Rows"
{
    Subtype = Test;

    // fields only, a row binds p to urn:xp again
    [Test]
    procedure FieldsOnly_RowRedeclaresSameUri_Imports()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50458, '<Items xmlns:p=''urn:xp''><Item xmlns:p=''urn:xp''><p:Code>Q1</p:Code><p:Name>n</p:Name></Item></Items>', 'ok:Q1=n;');
    end;

    // fields only, a row binds p to urn:other
    [Test]
    procedure FieldsOnly_RowRedeclaresOtherUri_SchemaError()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50458, '<Items xmlns:p=''urn:xp''><Item xmlns:p=''urn:other''><p:Code>Q1</p:Code><p:Name>n</p:Name></Item></Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:other''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml');
    end;
}

codeunit 50479 "NXP Attributes And Dates"
{
    Subtype = Test;

    // the attribute layout, Code prefixed into the port's namespace on the row
    [Test]
    procedure AttrLayout_PrefixedAttribute_NotDeclared()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50465, '<p:Items xmlns:p=''urn:xp''><p:Item p:Code=''Q1''><p:Name>n</p:Name></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Code'' attribute is not declared.|XmlPortInvalidXml');
    end;

    // the attribute layout, the document it reads
    [Test]
    procedure AttrLayout_Good_Imports()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50465, '<p:Items xmlns:p=''urn:xp''><p:Item Code=''Q1''><p:Name>n</p:Name></p:Item></p:Items>', 'ok:Q1=n;');
    end;

    // FormatEvaluate = Xml without prefixes, a Date the import does not read: main's short text is kept
    [Test]
    procedure PlainXmlDate_BadDate_KeepsMain()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50464, '<Items><Item><Code>Q1</Code><Due>xx</Due></Item></Items>', 'error:The format of the Date ''xx'' does not match your device''s date settings.|DateInvalid');
    end;
}

codeunit 50480 "NXP Row Attributes Before Init"
{
    Subtype = Test;

    // an unknown attribute on a row, the table element has OnAfterInitRecord: the schema error comes first
    [Test]
    procedure Init_Row_UnknownAttribute()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50466, '<p:Items xmlns:p=''urn:xp''><p:Item foo=''x''><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The ''foo'' attribute is not declared.|XmlPortInvalidXml');
    end;

    // an attribute prefixed into the port's namespace on a row, the table element has OnAfterInitRecord
    [Test]
    procedure Init_Row_PrefixedAttribute()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50466, '<p:Items xmlns:p=''urn:xp''><p:Item p:foo=''x''><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:Imported XML cannot validate with the schema: The ''urn:xp:foo'' attribute is not declared.|XmlPortInvalidXml');
    end;

    // a row without attributes: OnAfterInitRecord runs
    [Test]
    procedure Init_Row_NoAttribute_TriggerRuns()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50466, '<p:Items xmlns:p=''urn:xp''><p:Item><p:Code>Q1</p:Code><p:Name>n</p:Name></p:Item></p:Items>', 'error:init ran|Dialog');
    end;

    // a field attribute beside the unknown attribute, with OnAfterInitRecord: the order is not measured, main's answer
    [Test]
    procedure AttrInit_Row_UnknownAttribute_KeepsMain()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50467, '<p:Items xmlns:p=''urn:xp''><p:Item Code=''Q1'' foo=''x''><p:Name>n</p:Name></p:Item></p:Items>', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;

    // the declared field attribute only, with OnAfterInitRecord: the trigger runs
    [Test]
    procedure AttrInit_Row_DeclaredAttribute_TriggerRuns()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50467, '<p:Items xmlns:p=''urn:xp''><p:Item Code=''Q1''><p:Name>n</p:Name></p:Item></p:Items>', 'error:init ran|Dialog');
    end;
}

codeunit 50481 "NXP Fields Only Field Decl"
{
    Subtype = Test;

    // fields only, a field element binds p to urn:other: the schema check on its namespace (the rule of XpDefaultNsMatrix.al `H_fo_*`)
    [Test]
    procedure FieldsOnly_FieldRedeclaresOtherUri_NamesTheUri()
    var
        Helper: Codeunit "NXP Helper";
    begin
        Helper.Check(50458, '<Items xmlns:p=''urn:xp''><Item><p:Code xmlns:p=''urn:other''>Q1</p:Code><p:Name>n</p:Name></Item></Items>', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:other''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml');
    end;
}
