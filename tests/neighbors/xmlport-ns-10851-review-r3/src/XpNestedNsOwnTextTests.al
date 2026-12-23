// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-namespaces-property
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-usedefaultnamespace-property
// Scope: in-scope
// Fixtures used: Probe Observer (69160); the ports of XpNestedNsKeyPorts.al; the helper of XpNestedNsDepthTests.al
// Probe: the own text of a container (a text element with a child and its own value) on export, in the same port with and without the Namespaces property (cells O1 to O6, al-runner issue 10851). Result (BC 27.5, 28.5 and 29.0 alike): the own text is written after the last child, in the same place with and without Namespaces, for a child with a value (O1), an empty child (O2, written as <Severity />), two children (O4), a text attribute on the container (O5) and own text with markup characters (written escaped, a&lt;b&amp;c, O6). When the only child is skipped by its trigger (O3) the container is written as <Status>grp</Status> with its text on one line. Namespaces changes only the declarations on the root.
// BC versions: 27, 28, 29

codeunit 74595 "LT XNS Own Text Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: Codeunit "LT XNS Helper";
        Observer: Codeunit "Probe Observer";

    [Test]
    procedure XNS_O1_Export()
    begin
        Observer.Observe('with Namespaces', Helper.TryExportRaw(Xmlport::"LT XNS O1 Ns", TextEncoding::UTF8));
        Observer.Observe('without Namespaces', Helper.TryExportRaw(Xmlport::"LT XNS O1 Plain", TextEncoding::UTF8));
        Observer.Expect('with Namespaces', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>grp</Status>\r\n</Response>');
        Observer.Expect('without Namespaces', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>grp</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_O2_Export()
    begin
        Observer.Observe('with Namespaces', Helper.TryExportRaw(Xmlport::"LT XNS O2 Ns", TextEncoding::UTF8));
        Observer.Observe('without Namespaces', Helper.TryExportRaw(Xmlport::"LT XNS O2 Plain", TextEncoding::UTF8));
        Observer.Expect('with Namespaces', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity />grp</Status>\r\n</Response>');
        Observer.Expect('without Namespaces', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity />grp</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_O3_Export()
    begin
        Observer.Observe('with Namespaces', Helper.TryExportRaw(Xmlport::"LT XNS O3 Ns", TextEncoding::UTF8));
        Observer.Observe('without Namespaces', Helper.TryExportRaw(Xmlport::"LT XNS O3 Plain", TextEncoding::UTF8));
        Observer.Expect('with Namespaces', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>grp</Status>\r\n</Response>');
        Observer.Expect('without Namespaces', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>grp</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_O4_Export()
    begin
        Observer.Observe('with Namespaces', Helper.TryExportRaw(Xmlport::"LT XNS O4 Ns", TextEncoding::UTF8));
        Observer.Observe('without Namespaces', Helper.TryExportRaw(Xmlport::"LT XNS O4 Plain", TextEncoding::UTF8));
        Observer.Expect('with Namespaces', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>a</Severity>\r\n    <Detail>b</Detail>grp</Status>\r\n</Response>');
        Observer.Expect('without Namespaces', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>a</Severity>\r\n    <Detail>b</Detail>grp</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_O5_Export()
    begin
        Observer.Observe('with Namespaces', Helper.TryExportRaw(Xmlport::"LT XNS O5 Ns", TextEncoding::UTF8));
        Observer.Observe('without Namespaces', Helper.TryExportRaw(Xmlport::"LT XNS O5 Plain", TextEncoding::UTF8));
        Observer.Expect('with Namespaces', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status Ver="v1">\r\n    <Severity>severity</Severity>grp</Status>\r\n</Response>');
        Observer.Expect('without Namespaces', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status Ver="v1">\r\n    <Severity>severity</Severity>grp</Status>\r\n</Response>');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_O6_Export()
    begin
        Observer.Observe('with Namespaces', Helper.TryExportRaw(Xmlport::"LT XNS O6 Ns", TextEncoding::UTF8));
        Observer.Observe('without Namespaces', Helper.TryExportRaw(Xmlport::"LT XNS O6 Plain", TextEncoding::UTF8));
        Observer.Expect('with Namespaces', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>a&lt;b&amp;c</Status>\r\n</Response>');
        Observer.Expect('without Namespaces', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>a&lt;b&amp;c</Status>\r\n</Response>');
        Observer.Verify();
    end;
}
