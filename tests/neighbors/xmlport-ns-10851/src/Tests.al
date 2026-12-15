// Neighbors of the unused-prefix export (assumption xmlport-unused-namespace-prefix, corpus PR 2280): served cells and refused neighbors
codeunit 74820 "LT XNS Neighbor Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: Codeunit "LT XNS Helper";
        Observer: Codeunit "Probe Observer";

    [Test]
    procedure XNS_A1_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS A1", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" Ver="v1" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_A3_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS A3", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity Ver="v1">ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_A4_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS A4", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status Ver="v1">\r\n    <Severity>severity</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_B1_Import()
    var
        Log: Codeunit "LT XNS Log";
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS B1", TextEncoding::UTF8));
        Log.Clear();
        Observer.Observe('declarations and default ns import', Helper.TryImport(Xmlport::"LT XNS B1", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response"><Status>ok</Status></Response>', TextEncoding::UTF8));
        Observer.Observe('declarations and default ns values', Log.Text());
        Log.Clear();
        Observer.Observe('default ns only import', Helper.TryImport(Xmlport::"LT XNS B1", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns="urn:lt:xns:response"><Status>ok</Status></Response>', TextEncoding::UTF8));
        Observer.Observe('default ns only values', Log.Text());
        Log.Clear();
        Observer.Observe('declarations only import', Helper.TryImport(Xmlport::"LT XNS B1", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><Status>ok</Status></Response>', TextEncoding::UTF8));
        Observer.Observe('declarations only values', Log.Text());
        Log.Clear();
        Observer.Observe('other default ns import', Helper.TryImport(Xmlport::"LT XNS B1", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:other"><Status>ok</Status></Response>', TextEncoding::UTF8));
        Observer.Observe('other default ns values', Log.Text());
        Log.Clear();
        Observer.Observe('no namespace import', Helper.TryImport(Xmlport::"LT XNS B1", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response><Status>ok</Status></Response>', TextEncoding::UTF8));
        Observer.Observe('no namespace values', Log.Text());
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>ok</Status>\r\n</Response>');
        Observer.Expect('declarations and default ns import', 'ok');
        Observer.Expect('declarations and default ns values', 'Status=ok;');
        Observer.Expect('default ns only import', 'ok');
        Observer.Expect('default ns only values', 'Status=ok;');
        Observer.Expect('declarations only import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('declarations only values', '');
        Observer.Expect('other default ns import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('other default ns values', '');
        Observer.Expect('no namespace import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('no namespace values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_B2_Import()
    var
        Log: Codeunit "LT XNS Log";
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS B2", TextEncoding::UTF8));
        Log.Clear();
        Observer.Observe('declarations and default ns import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('declarations and default ns values', Log.Text());
        Log.Clear();
        Observer.Observe('default ns only import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('default ns only values', Log.Text());
        Log.Clear();
        Observer.Observe('declarations only import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('declarations only values', Log.Text());
        Log.Clear();
        Observer.Observe('other default ns import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:other"><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('other default ns values', Log.Text());
        Log.Clear();
        Observer.Observe('no namespace import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('no namespace values', Log.Text());
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Expect('declarations and default ns import', 'ok');
        Observer.Expect('declarations and default ns values', 'Severity=ok;');
        Observer.Expect('default ns only import', 'ok');
        Observer.Expect('default ns only values', 'Severity=ok;');
        Observer.Expect('declarations only import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('declarations only values', '');
        Observer.Expect('other default ns import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('other default ns values', '');
        Observer.Expect('no namespace import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('no namespace values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_B5_Import()
    var
        Log: Codeunit "LT XNS Log";
    begin
        Log.Clear();
        Observer.Observe('declarations and default ns import', Helper.TryImport(Xmlport::"LT XNS B5", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response"><Status><Severity>s1</Severity><Detail>d1</Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('declarations and default ns values', Log.Text());
        Log.Clear();
        Observer.Observe('default ns only import', Helper.TryImport(Xmlport::"LT XNS B5", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns="urn:lt:xns:response"><Status><Severity>s1</Severity><Detail>d1</Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('default ns only values', Log.Text());
        Log.Clear();
        Observer.Observe('declarations only import', Helper.TryImport(Xmlport::"LT XNS B5", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><Status><Severity>s1</Severity><Detail>d1</Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('declarations only values', Log.Text());
        Log.Clear();
        Observer.Observe('other default ns import', Helper.TryImport(Xmlport::"LT XNS B5", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:other"><Status><Severity>s1</Severity><Detail>d1</Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('other default ns values', Log.Text());
        Log.Clear();
        Observer.Observe('no namespace import', Helper.TryImport(Xmlport::"LT XNS B5", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response><Status><Severity>s1</Severity><Detail>d1</Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('no namespace values', Log.Text());
        Observer.Expect('declarations and default ns import', 'ok');
        Observer.Expect('declarations and default ns values', 'Severity=s1;Detail=d1;');
        Observer.Expect('default ns only import', 'ok');
        Observer.Expect('default ns only values', 'Severity=s1;Detail=d1;');
        Observer.Expect('declarations only import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('declarations only values', '');
        Observer.Expect('other default ns import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('other default ns values', '');
        Observer.Expect('no namespace import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('no namespace values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_B6_Import()
    var
        Log: Codeunit "LT XNS Log";
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS B6", TextEncoding::UTF8));
        Log.Clear();
        Observer.Observe('declarations and default ns import', Helper.TryImport(Xmlport::"LT XNS B6", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('declarations and default ns values', Log.Text());
        Log.Clear();
        Observer.Observe('default ns only import', Helper.TryImport(Xmlport::"LT XNS B6", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('default ns only values', Log.Text());
        Log.Clear();
        Observer.Observe('other default ns import', Helper.TryImport(Xmlport::"LT XNS B6", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:other"><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('other default ns values', Log.Text());
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Expect('declarations and default ns import', 'ok');
        Observer.Expect('declarations and default ns values', 'Severity=ok;');
        Observer.Expect('default ns only import', 'ok');
        Observer.Expect('default ns only values', 'Severity=ok;');
        Observer.Expect('other default ns import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('other default ns values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_D1_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS D1", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>ok</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_D2_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS D2", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_D3_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS D3", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Detail>\r\n      <Severity>ok</Severity>\r\n    </Detail>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_E1_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS E1", TextEncoding::UTF16));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-16" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_G0_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS G0", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status />\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_G1_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS G1", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity />\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_G2_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS G2", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>grp</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_L1_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS L1", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>status</Status>\r\n  <Severity>severity</Severity>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_L2_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS L2", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>\r\n    <Detail>detail</Detail>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_L3_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS L3", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>\r\n    <Detail>detail</Detail>\r\n    <Reason>reason</Reason>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_M1_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS M1", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Hint>hint</Hint>\r\n  <Status>\r\n    <Severity>severity</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N1_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N1", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N11_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N11", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="urn:microsoft-dynamics-nav/xmlports/x74753" xmlns="urn:lt:xns:response">\r\n  <Status>ok</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N3_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N3", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:lt="urn:lt:xns:third" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N4_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N4", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N5_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N5", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:a" xmlns:bb="urn:lt:xns:b" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N6_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N6", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="urn:lt:xns:response" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <xsd:Status>\r\n    <xsd:Severity>ok</xsd:Severity>\r\n  </xsd:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N7_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N7", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N8_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N8", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="urn:microsoft-dynamics-nav/xmlports/x74750" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_N9_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS N9", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <xsd:Status>ok</xsd:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_T1_Export()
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
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS T1", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Item Id="1">\r\n    <Name>one</Name>\r\n  </Item>\r\n  <Item Id="2">\r\n    <Name>two</Name>\r\n  </Item>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_T10_Export()
    var
        Row: Record "LT XNS Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Name := 'one';
        Row.Insert();
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS T10", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Item Id="1">\r\n      <Name>one</Name>\r\n    </Item>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_T11_Export()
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
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS T11", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Item>\r\n      <Tag>tag</Tag>\r\n      <Name>one</Name>\r\n    </Item>\r\n    <Item>\r\n      <Tag>tag</Tag>\r\n      <Name>two</Name>\r\n    </Item>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_T2_Export()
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
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS T2", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Item Id="1">\r\n      <Name>one</Name>\r\n    </Item>\r\n    <Item Id="2">\r\n      <Name>two</Name>\r\n    </Item>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_T3_Export()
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
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS T3", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Item>\r\n    <Id>1</Id>\r\n    <Name>one</Name>\r\n  </Item>\r\n  <Item>\r\n    <Id>2</Id>\r\n    <Name>two</Name>\r\n  </Item>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_T5_Export()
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
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS T5", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Hint>hint</Hint>\r\n  <Item Id="1">\r\n    <Name>one</Name>\r\n  </Item>\r\n  <Item Id="2">\r\n    <Name>two</Name>\r\n  </Item>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_X1_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS X1", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <State>\r\n    <Sev>severity</Sev>\r\n  </State>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_X2_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS X2", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_X4_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS X4", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_X5_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS X5", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>a&lt;b&amp;c</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Z1_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS Z1", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Z2_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS Z2", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Z3_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS Z3", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:microsoft-dynamics-nav/xmlports/x74756">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Z7_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS Z7", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R1_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R1", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R2_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R2", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R3_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R3", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R4_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R4", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R5_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R5", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R6_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R6", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R7_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R7", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R8_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R8", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R9_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R9", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R10_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R10", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R12_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R12", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R13_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R13", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R14_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R14", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;

}
