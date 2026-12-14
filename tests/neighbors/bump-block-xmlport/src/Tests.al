codeunit 50490 "NXB Helper"
{
    procedure Check(PortId: Integer; Doc: Text; Expected: Text; Inserts: Integer)
    var
        Counter: Codeunit "NXB Insert Counter";
        B: Record "NXB Blob" temporary;
        OS: OutStream;
        InS: InStream;
        Actual: Text;
    begin
        Counter.Reset();
        B.Data.CreateOutStream(OS, TextEncoding::UTF8);
        OS.WriteText(Doc);
        B.Data.CreateInStream(InS);
        ClearLastError();
        asserterror begin
            Xmlport.Import(PortId, InS);
            Error('imported');
        end;
        Actual := GetLastErrorText() + '|' + GetLastErrorCode();
        if (Actual <> Expected) or (Counter.Count() <> Inserts) then
            Error('expected [%1] inserts=%2 but was [%3] inserts=%4', Expected, Inserts, Actual, Counter.Count());
    end;

    procedure Root(Rows: Text): Text
    begin
        exit('<p:Items xmlns:p=''urn:xp''>' + Rows + '</p:Items>');
    end;

    procedure Row(Code: Text): Text
    begin
        exit('<p:Item><p:Code>' + Code + '</p:Code><p:Name>n</p:Name><p:Qty>1</p:Qty></p:Item>');
    end;

    procedure MinOccurs(Name: Text): Text
    begin
        exit('The Element <' + Name + '> is expected by Min Occurs value: Once. Element received: <' + Name + '>.|XmlPortMetadata');
    end;

    procedure PrefixEmpty(): Text
    begin
        exit('The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess');
    end;
}

// the shapes the corpus measures (XpPrefixedImportWhole.al Document_Structure_Errors, RowErrors_AfterGoodRow_SubscriberCount)
codeunit 50491 "NXB Served"
{
    Subtype = Test;

    [Test]
    procedure Item_DefaultNs_PlainFields()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root('<Item xmlns=''urn:xp''><Code>A1</Code><Name>a</Name><Qty>1</Qty></Item>'), H.MinOccurs('Item'), 0);
    end;

    [Test]
    procedure Item_DefaultNs_PrefixedFields()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root('<Item xmlns=''urn:xp''><p:Code>A1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></Item>'), H.MinOccurs('Item'), 0);
    end;

    [Test]
    procedure Field_Second_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root('<p:Item><p:Code>A1</p:Code><Name xmlns=''urn:xp''>a</Name><p:Qty>1</p:Qty></p:Item>'), H.MinOccurs('Name'), 0);
    end;

    [Test]
    procedure GoodRow_ThenItem_DefaultNs_PlainFields()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root(H.Row('R1') + '<Item xmlns=''urn:xp''><Code>Q2</Code><Name>b</Name><Qty>2</Qty></Item>'), 'The Element <Item> is unexpected.|XmlPortUnexpectedElement', 1);
    end;
}

// the neighbors of the served shapes: main's answer stays
codeunit 50492 "NXB Kept"
{
    Subtype = Test;

    // a namespace the port does not have, as the first row
    [Test]
    procedure Item_DefaultNsOther_FirstRow()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root('<Item xmlns=''urn:z''/>'), H.PrefixEmpty(), 0);
    end;

    // a namespace the port does not have, with content, after a row
    [Test]
    procedure Item_DefaultNsOther_WithContent_AfterRow()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root(H.Row('R1') + '<Item xmlns=''urn:z''><p:Code>Q2</p:Code></Item>'), H.PrefixEmpty(), 0);
    end;

    // the port's namespace, an element without the three fields
    [Test]
    procedure Item_DefaultNs_Empty()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root('<Item xmlns=''urn:xp''/>'), H.PrefixEmpty(), 0);
    end;

    // the port's namespace, fields of both kinds
    [Test]
    procedure Item_DefaultNs_MixedFields()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root('<Item xmlns=''urn:xp''><p:Code>A1</p:Code><Name>a</Name><Qty>1</Qty></Item>'), H.PrefixEmpty(), 0);
    end;

    // the port's namespace, a second attribute
    [Test]
    procedure Item_DefaultNs_ExtraAttribute()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root('<Item xmlns=''urn:xp'' x=''1''><Code>A1</Code><Name>a</Name><Qty>1</Qty></Item>'), H.PrefixEmpty(), 0);
    end;

    // the first and the third field element
    [Test]
    procedure Field_First_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root('<p:Item><Code xmlns=''urn:xp''>A1</Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure Field_Third_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root('<p:Item><p:Code>A1</p:Code><p:Name>a</p:Name><Qty xmlns=''urn:xp''>1</Qty></p:Item>'), H.PrefixEmpty(), 0);
    end;

    // the second field element in a namespace the port does not have
    [Test]
    procedure Field_Second_DefaultNsOther()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root('<p:Item><p:Code>A1</p:Code><Name xmlns=''urn:z''>a</Name><p:Qty>1</p:Qty></p:Item>'), H.PrefixEmpty(), 0);
    end;

    // the second field element of the second row
    [Test]
    procedure Field_Second_DefaultNs_SecondRow()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root(H.Row('R1') + '<p:Item><p:Code>Q2</p:Code><Name xmlns=''urn:xp''>b</Name><p:Qty>2</p:Qty></p:Item>'), H.PrefixEmpty(), 0);
    end;

    // the second field element of an incomplete row
    [Test]
    procedure Field_Second_DefaultNs_IncompleteRow()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root('<p:Item><p:Code>A1</p:Code><Name xmlns=''urn:xp''>a</Name></p:Item>'), H.PrefixEmpty(), 0);
    end;

    // an empty default namespace on a prefixed row imports (XpPrefixedImportWhole.al:1203 `empty default namespace on the item`)
    [Test]
    procedure Item_EmptyDefaultNs_Prefixed_Imports()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root('<p:Item xmlns=''''><p:Code>A1</p:Code><p:Name>a</p:Name><p:Qty>1</p:Qty></p:Item>'), 'imported|Dialog', 1);
    end;

    // two field elements: not the measured layout
    [Test]
    procedure TwoFields_Item_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50483, H.Root('<Item xmlns=''urn:xp''><Code>A1</Code><Name>a</Name></Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure TwoFields_Field_Second_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50483, H.Root('<p:Item><p:Code>A1</p:Code><Name xmlns=''urn:xp''>a</Name></p:Item>'), H.PrefixEmpty(), 0);
    end;
}

// the port properties the probe port does not have: main's answer stays
codeunit 50493 "NXB Kept Ports"
{
    Subtype = Test;

    [Test]
    procedure UseLax_Item_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50484, H.Root('<Item xmlns=''urn:xp''><Code>A1</Code><Name>a</Name><Qty>1</Qty></Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure UseLax_Field_Second_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50484, H.Root('<p:Item><p:Code>A1</p:Code><Name xmlns=''urn:xp''>a</Name><p:Qty>1</p:Qty></p:Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure UseLax_AfterRow_Item_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50484, H.Root(H.Row('R1') + '<Item xmlns=''urn:xp''><Code>Q2</Code><Name>b</Name><Qty>2</Qty></Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure MinZeroTable_Item_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50485, H.Root('<Item xmlns=''urn:xp''><Code>A1</Code><Name>a</Name><Qty>1</Qty></Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure MinZeroTable_Field_Second_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50485, H.Root('<p:Item><p:Code>A1</p:Code><Name xmlns=''urn:xp''>a</Name><p:Qty>1</p:Qty></p:Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure MinZeroTable_AfterRow_Item_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50485, H.Root(H.Row('R1') + '<Item xmlns=''urn:xp''><Code>Q2</Code><Name>b</Name><Qty>2</Qty></Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure MinZeroField_Item_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50486, H.Root('<Item xmlns=''urn:xp''><Code>A1</Code><Name>a</Name><Qty>1</Qty></Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure MinZeroField_Field_Second_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50486, H.Root('<p:Item><p:Code>A1</p:Code><Name xmlns=''urn:xp''>a</Name><p:Qty>1</p:Qty></p:Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure MinZeroField_AfterRow_Item_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50486, H.Root(H.Row('R1') + '<Item xmlns=''urn:xp''><Code>Q2</Code><Name>b</Name><Qty>2</Qty></Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure XmlName_Item_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50487, H.Root('<Item xmlns=''urn:xp''><Code>A1</Code><Name>a</Name><Qty>1</Qty></Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure XmlName_Field_Second_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50487, H.Root('<p:Item><p:Code>A1</p:Code><Name xmlns=''urn:xp''>a</Name><p:Qty>1</p:Qty></p:Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure XmlName_AfterRow_Item_DefaultNs()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50487, H.Root(H.Row('R1') + '<Item xmlns=''urn:xp''><Code>Q2</Code><Name>b</Name><Qty>2</Qty></Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure GoodRow_ThenItem_DefaultNs_PrefixedFields()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root(H.Row('R1') + '<Item xmlns=''urn:xp''><p:Code>Q2</p:Code><p:Name>b</p:Name><p:Qty>2</p:Qty></Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure TwoGoodRows_ThenItem_DefaultNs_PlainFields()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root(H.Row('R1') + H.Row('R2') + '<Item xmlns=''urn:xp''><Code>Q3</Code><Name>c</Name><Qty>3</Qty></Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure TwoGoodRows_ThenItem_DefaultNs_PrefixedFields()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root(H.Row('R1') + H.Row('R2') + '<Item xmlns=''urn:xp''><p:Code>Q3</p:Code><p:Name>c</p:Name><p:Qty>3</p:Qty></Item>'), H.PrefixEmpty(), 0);
    end;

    [Test]
    procedure TwoGoodRows_ThenItem_DefaultNsOther()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, H.Root(H.Row('R1') + H.Row('R2') + '<Item xmlns=''urn:z''/>'), H.PrefixEmpty(), 0);
    end;

    // a root in no namespace the port finds, with a nested element that inherits a default namespace
    [Test]
    procedure OtherRoot_DefaultNs_NestedInherits()
    var
        H: Codeunit "NXB Helper";
    begin
        H.Check(50482, '<Other xmlns=''urn:xp''><Item><Code>A1</Code></Item></Other>', 'Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml', 0);
    end;
}
