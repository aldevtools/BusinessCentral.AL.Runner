// The premise of the Namespaces rule (assumption xmlport-unused-namespace-prefix): the same port without its Namespaces property is
// served by main. Every cell of corpus PR 2280 that is a port with unused prefixes, written without them; the expectation is the
// cell's with the root declarations left out. Not here: A4 (its attribute names a prefix), N6 and N9 (the elements are written with a prefix),
// Z3 (BC's namespace of the port holds the id of the port). G2 shows the own text of a container: main refuses it, so it is a step of its own. Each test passes on main and on head (no row in differences.tsv).
codeunit 74821 "LT XNS Plain Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: Codeunit "LT XNS Helper";
        Observer: Codeunit "Probe Observer";

    [Test]
    procedure XNS_A1_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS A1 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response Ver="v1" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_A3_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS A3 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity Ver="v1">ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_B1_Import_Plain()
    var
        Log: Codeunit "LT XNS Log";
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS B1 Plain", TextEncoding::UTF8));
        Log.Clear();
        Log.Clear();
        Observer.Observe('default ns only import', Helper.TryImport(Xmlport::"LT XNS B1 Plain", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns="urn:lt:xns:response"><Status>ok</Status></Response>', TextEncoding::UTF8));
        Observer.Observe('default ns only values', Log.Text());
        Log.Clear();
        Log.Clear();
        Log.Clear();
        Observer.Observe('no namespace import', Helper.TryImport(Xmlport::"LT XNS B1 Plain", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response><Status>ok</Status></Response>', TextEncoding::UTF8));
        Observer.Observe('no namespace values', Log.Text());
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>ok</Status>\r\n</Response>');
        Observer.Expect('default ns only import', 'ok');
        Observer.Expect('default ns only values', 'Status=ok;');
        Observer.Expect('no namespace import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('no namespace values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_B2_Import_Plain()
    var
        Log: Codeunit "LT XNS Log";
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS B2 Plain", TextEncoding::UTF8));
        Log.Clear();
        Log.Clear();
        Observer.Observe('default ns only import', Helper.TryImport(Xmlport::"LT XNS B2 Plain", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('default ns only values', Log.Text());
        Log.Clear();
        Log.Clear();
        Log.Clear();
        Observer.Observe('no namespace import', Helper.TryImport(Xmlport::"LT XNS B2 Plain", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('no namespace values', Log.Text());
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Expect('default ns only import', 'ok');
        Observer.Expect('default ns only values', 'Severity=ok;');
        Observer.Expect('no namespace import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('no namespace values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_B5_Import_Plain()
    var
        Log: Codeunit "LT XNS Log";
    begin
        Log.Clear();
        Log.Clear();
        Observer.Observe('default ns only import', Helper.TryImport(Xmlport::"LT XNS B5 Plain", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns="urn:lt:xns:response"><Status><Severity>s1</Severity><Detail>d1</Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('default ns only values', Log.Text());
        Log.Clear();
        Log.Clear();
        Log.Clear();
        Observer.Observe('no namespace import', Helper.TryImport(Xmlport::"LT XNS B5 Plain", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response><Status><Severity>s1</Severity><Detail>d1</Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('no namespace values', Log.Text());
        Observer.Expect('default ns only import', 'ok');
        Observer.Expect('default ns only values', 'Severity=s1;Detail=d1;');
        Observer.Expect('no namespace import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('no namespace values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_B6_Import_Plain()
    var
        Log: Codeunit "LT XNS Log";
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS B6 Plain", TextEncoding::UTF8));
        Log.Clear();
        Log.Clear();
        Observer.Observe('default ns only import', Helper.TryImport(Xmlport::"LT XNS B6 Plain", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('default ns only values', Log.Text());
        Log.Clear();
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response>\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Expect('default ns only import', 'ok');
        Observer.Expect('default ns only values', 'Severity=ok;');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_D1_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS D1 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>ok</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_D2_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS D2 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_D3_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS D3 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Detail>\r\n      <Severity>ok</Severity>\r\n    </Detail>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_E1_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS E1 Plain", TextEncoding::UTF16));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-16" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_G0_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS G0 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status />\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_G1_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS G1 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity />\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_G2_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS G2 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>grp</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_L1_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS L1 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>status</Status>\r\n  <Severity>severity</Severity>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_L2_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS L2 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>\r\n    <Detail>detail</Detail>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_L3_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS L3 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>\r\n    <Detail>detail</Detail>\r\n    <Reason>reason</Reason>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_M1_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS M1 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Hint>hint</Hint>\r\n  <Status>\r\n    <Severity>severity</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N1_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N1 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N11_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N11 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>ok</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N3_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N3 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N4_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N4 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N5_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N5 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N7_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N7 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N8_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N8 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_T1_Export_Plain()
    var
        Row: Record "LT XNS Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Name := 'one';
        Row.Insert();
        Row.Init();
        Row.Id := 2;
        Row.Name := 'two';
        Row.Insert();
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS T1 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Item Id="1">\r\n    <Name>one</Name>\r\n  </Item>\r\n  <Item Id="2">\r\n    <Name>two</Name>\r\n  </Item>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_T10_Export_Plain()
    var
        Row: Record "LT XNS Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Name := 'one';
        Row.Insert();
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS T10 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Item Id="1">\r\n      <Name>one</Name>\r\n    </Item>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_T11_Export_Plain()
    var
        Row: Record "LT XNS Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Name := 'one';
        Row.Insert();
        Row.Init();
        Row.Id := 2;
        Row.Name := 'two';
        Row.Insert();
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS T11 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Item>\r\n      <Tag>tag</Tag>\r\n      <Name>one</Name>\r\n    </Item>\r\n    <Item>\r\n      <Tag>tag</Tag>\r\n      <Name>two</Name>\r\n    </Item>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_T2_Export_Plain()
    var
        Row: Record "LT XNS Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Name := 'one';
        Row.Insert();
        Row.Init();
        Row.Id := 2;
        Row.Name := 'two';
        Row.Insert();
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS T2 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Item Id="1">\r\n      <Name>one</Name>\r\n    </Item>\r\n    <Item Id="2">\r\n      <Name>two</Name>\r\n    </Item>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_T3_Export_Plain()
    var
        Row: Record "LT XNS Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Name := 'one';
        Row.Insert();
        Row.Init();
        Row.Id := 2;
        Row.Name := 'two';
        Row.Insert();
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS T3 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Item>\r\n    <Id>1</Id>\r\n    <Name>one</Name>\r\n  </Item>\r\n  <Item>\r\n    <Id>2</Id>\r\n    <Name>two</Name>\r\n  </Item>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_T5_Export_Plain()
    var
        Row: Record "LT XNS Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Name := 'one';
        Row.Insert();
        Row.Init();
        Row.Id := 2;
        Row.Name := 'two';
        Row.Insert();
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS T5 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Hint>hint</Hint>\r\n  <Item Id="1">\r\n    <Name>one</Name>\r\n  </Item>\r\n  <Item Id="2">\r\n    <Name>two</Name>\r\n  </Item>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_X1_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS X1 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <State>\r\n    <Sev>severity</Sev>\r\n  </State>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_X2_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS X2 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_X4_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS X4 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_X5_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS X5 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>a&lt;b&amp;c</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Z1_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS Z1 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response>\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Z2_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS Z2 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response>\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Z7_Export_Plain()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS Z7 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response>\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;
    [Test]
    procedure XNS_H1_Export_Plain()
    var
        Row: Record "LT XNS Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Name := 'one';
        Row.Insert();
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS H1 Plain", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Line-Item Id="1">\r\n    <Name>one</Name>\r\n  </Line-Item>\r\n</Response>');
        Observer.Verify();
    end;

}
