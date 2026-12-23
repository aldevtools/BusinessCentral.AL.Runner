// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-namespaces-property
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-usedefaultnamespace-property
// Scope: in-scope
// Fixtures used: Probe Observer (69160); the ports of XpNestedNsOwnPrefixPorts.al; the helper of XpNestedNsDepthTests.al
// Probe: which prefix the elements take with three or more prefixes of the default namespace uri (W1 to W9), and where a container's own text goes with a prefix relation and with up to three children (P1 to P11). Result (local BC 28.5 on Linux): the elements take the prefix declared LAST among those with the default namespace uri, with three and four prefixes in any order and with another uri between or after them. A container's own text is written after its last child in every relation (default namespace uri, two prefixes with another uri, the own namespace of the port), and the prefix changes only the element names, not the place of the text.
// BC versions: 27, 28, 29

codeunit 67001 "LT XNS Own Prefix Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: Codeunit "LT XNS Helper";
        Observer: Codeunit "Probe Observer";

    [Test]
    procedure XNS_P1_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS P1", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <aa:Status>\r\n    <aa:Severity>severity</aa:Severity>grp</aa:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_P2_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS P2", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:response" xmlns:bb="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <bb:Status>\r\n    <bb:Severity>severity</bb:Severity>grp</bb:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_P3_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS P3", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>grp</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_P4_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS P4", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="urn:microsoft-dynamics-nav/xmlports/x67003" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>grp</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_P5_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS P5", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <aa:Status>\r\n    <aa:Severity>a</aa:Severity>\r\n    <aa:Detail>b</aa:Detail>grp</aa:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_P6_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS P6", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <aa:Status>grp</aa:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_P7_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS P7", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <aa:Status>\r\n    <aa:Severity />grp</aa:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_P8_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS P8", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <aa:Status>\r\n    <aa:Severity>severity</aa:Severity>a&lt;b&amp;c</aa:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_P9_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS P9", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>a</Severity>\r\n    <Detail>b</Detail>\r\n    <Code>c</Code>grp</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_P10_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS P10", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <aa:Status>\r\n    <aa:Severity>a</aa:Severity>\r\n    <aa:Detail>b</aa:Detail>\r\n    <aa:Code>c</aa:Code>grp</aa:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_P11_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS P11", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>a</Severity>\r\n    <Code>c</Code>grp</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_W1_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS W1", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:response" xmlns:bb="urn:lt:xns:response" xmlns:cc="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <cc:Status>\r\n    <cc:Severity>ok</cc:Severity>\r\n  </cc:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_W2_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS W2", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:cc="urn:lt:xns:response" xmlns:bb="urn:lt:xns:response" xmlns:aa="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <aa:Status>\r\n    <aa:Severity>ok</aa:Severity>\r\n  </aa:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_W3_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS W3", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:bb="urn:lt:xns:response" xmlns:cc="urn:lt:xns:response" xmlns:aa="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <aa:Status>\r\n    <aa:Severity>ok</aa:Severity>\r\n  </aa:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_W4_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS W4", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:response" xmlns:bb="urn:lt:xns:response" xmlns:cc="urn:lt:xns:response" xmlns:dd="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <dd:Status>\r\n    <dd:Severity>ok</dd:Severity>\r\n  </dd:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_W5_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS W5", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:dd="urn:lt:xns:response" xmlns:cc="urn:lt:xns:response" xmlns:bb="urn:lt:xns:response" xmlns:aa="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <aa:Status>\r\n    <aa:Severity>ok</aa:Severity>\r\n  </aa:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_W6_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS W6", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:response" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:bb="urn:lt:xns:response" xmlns:cc="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <cc:Status>\r\n    <cc:Severity>ok</cc:Severity>\r\n  </cc:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_W7_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS W7", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:response" xmlns:bb="urn:lt:xns:response" xmlns:zz="urn:lt:xns:other" xmlns="urn:lt:xns:response">\r\n  <bb:Status>\r\n    <bb:Severity>ok</bb:Severity>\r\n  </bb:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_W8_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS W8", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:response" xmlns:zz="urn:lt:xns:other" xmlns="urn:lt:xns:response">\r\n  <aa:Status>\r\n    <aa:Severity>ok</aa:Severity>\r\n  </aa:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_W9_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS W9", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:zz="urn:lt:xns:other" xmlns:aa="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <aa:Status>\r\n    <aa:Severity>ok</aa:Severity>\r\n  </aa:Status>\r\n</Response>');
        Observer.Verify();
    end;
}
