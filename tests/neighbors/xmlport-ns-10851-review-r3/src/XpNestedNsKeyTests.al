// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-namespaces-property
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-usedefaultnamespace-property
// Scope: in-scope
// Fixtures used: Probe Observer (69160); the ports, the row table and the log of XpNestedNsPorts.al and XpNestedNsKeyPorts.al; the helper of XpNestedNsDepthTests.al
// Probe: an Xml port with Namespaces prefixes whose uri equals an element namespace, exported (cells K1 to K5, al-runner issue 10851; builds on cells N6 to N9 of XpNestedNsPrefixTests.al). Result (BC 27.5, 28.5 and 29.0 alike, local BC on Linux): when two prefixes carry the uri of the element namespace, the elements below the root take the prefix declared LAST in the Namespaces property (K1: bb, K1b: aa when the order is reversed; not the first, not alphabetical); the root stays unprefixed. With UseDefaultNamespace alone, a prefix with the own uri of the port (urn:microsoft-dynamics-nav/xmlports/x<id>) is used by the elements like a prefix with the default namespace uri (K2). The same prefix is written on table elements and field elements (K3) and a text attribute stays without prefix (K4). Prefixes whose uri no element is in change only the declaration list, also when two share a uri and one carries the own uri of the port (K5).
// BC versions: 27, 28, 29

codeunit 74594 "LT XNS Key Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: Codeunit "LT XNS Helper";
        Observer: Codeunit "Probe Observer";

    [Test]
    procedure XNS_K1_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS K1", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:response" xmlns:bb="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <bb:Status>\r\n    <bb:Severity>ok</bb:Severity>\r\n  </bb:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_K1b_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS K1b", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:bb="urn:lt:xns:response" xmlns:aa="urn:lt:xns:response" xmlns="urn:lt:xns:response">\r\n  <aa:Status>\r\n    <aa:Severity>ok</aa:Severity>\r\n  </aa:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_K2_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS K2", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="urn:microsoft-dynamics-nav/xmlports/x74575" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:microsoft-dynamics-nav/xmlports/x74575">\r\n  <xsd:Status>\r\n    <xsd:Severity>ok</xsd:Severity>\r\n  </xsd:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_K3_Export()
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
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS K3", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="urn:lt:xns:response" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <xsd:Item Id="1">\r\n    <xsd:Name>one</xsd:Name>\r\n  </xsd:Item>\r\n  <xsd:Item Id="2">\r\n    <xsd:Name>two</xsd:Name>\r\n  </xsd:Item>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_K4_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS K4", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="urn:lt:xns:response" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <xsd:Status Ver="v1">\r\n    <xsd:Severity>ok</xsd:Severity>\r\n  </xsd:Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_K5_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS K5", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:aa="urn:lt:xns:shared" xmlns:bb="urn:lt:xns:shared" xmlns:cc="urn:microsoft-dynamics-nav/xmlports/x74578" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>ok</Severity>\r\n  </Status>\r\n</Response>');
        Observer.Verify();
    end;
}
