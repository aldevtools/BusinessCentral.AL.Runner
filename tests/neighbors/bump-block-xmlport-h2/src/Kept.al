codeunit 62980 "NXH Kept"
{
    Subtype = Test;

    [Test]
    procedure Break_One2Fields_BogusRow()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62966, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Bogus/></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure Break_One2Fields_BogusRoot()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62966, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Bogus/></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure Break_OneLax3_BogusRow()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62967, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Bogus/></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure Break_OneLax3_BogusRoot()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62967, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Bogus/></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure Break_OneInsTriggers_BogusRow()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62968, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Bogus/></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure Break_OneInsTriggers_BogusRoot()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62968, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Bogus/></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure Break_TwoLax2_BogusRow()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62969, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Bogus/></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure Break_TwoLax2_BogusRoot()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62969, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Bogus/></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure FieldsOnlyLax_NoTriggers_Control()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62964, '<Items xmlns:p="urn:xp"><Item><p:Code>Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'ok ## rows=Q1=n:0:0;S0=s:0:0; ## trace=V.Name n,T.OnInsert Q1,S.OnAfterInsert Q1,');
        Observer.Verify();
    end;

    [Test]
    procedure FieldsOnlyLax_NoTriggers_FieldOtherUri()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62964, '<Items xmlns:p="urn:xp"><Item><p:Code xmlns:p="urn:other">Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'ok ## rows=Q1=n:0:0;S0=s:0:0; ## trace=V.Name n,T.OnInsert Q1,S.OnAfterInsert Q1,');
        Observer.Verify();
    end;

    [Test]
    procedure FieldsOnlyLax_OnlyBeforeInsert_Control()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62965, '<Items xmlns:p="urn:xp"><Item><p:Code>Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'ok ## rows=Q1=n:0:0;S0=s:0:0; ## trace=V.Name n,BeforeInsert Q1,T.OnInsert Q1,S.OnAfterInsert Q1,');
        Observer.Verify();
    end;

    [Test]
    procedure FieldsOnlyLax_OnlyBeforeInsert_FieldOtherUri()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62965, '<Items xmlns:p="urn:xp"><Item><p:Code xmlns:p="urn:other">Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'ok ## rows=Q1=n:0:0;S0=s:0:0; ## trace=V.Name n,BeforeInsert Q1,T.OnInsert Q1,S.OnAfterInsert Q1,');
        Observer.Verify();
    end;

    [Test]
    procedure OneTrig_FieldAttribute()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62961, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp" a="1">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure OneTrig_BelowField()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62961, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code xmlns="urn:xp"><x/></p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure OneTrig_RowTextFirst()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62961, '<p:Items xmlns:p="urn:xp"><p:Item>x<p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure OneTrig_DefaultNsOnRow()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62961, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure OneTrig_FieldOtherDefaultNs()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62961, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:other">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure TwoPrefixes_FieldAttribute()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62962, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp" a="1">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure TwoPrefixes_BelowField()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62962, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code xmlns="urn:xp"><x/></p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure TwoPrefixes_RowTextFirst()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62962, '<p:Items xmlns:p="urn:xp"><p:Item>x<p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure TwoPrefixes_DefaultNsOnRow()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62962, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure TwoPrefixes_FieldOtherDefaultNs()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "NXH Helper";
    begin
        Observer.Observe('import', H.ImportB(62962, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:other">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The prefix  is not defined in the Namespaces property of the XMLPort.|XmlPortNodeProcess ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;
}
