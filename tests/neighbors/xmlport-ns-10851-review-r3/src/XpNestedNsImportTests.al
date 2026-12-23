// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-namespaces-property
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-usedefaultnamespace-property
// Scope: in-scope
// Fixtures used: Probe Observer (69160); the ports, the row table and the log of XpNestedNsPorts.al
// Probe: an Xml port that declares Namespaces prefixes no element uses, with text elements nested one to four levels below the root, groups with several leaves, attributes and table elements (al-runner issue 10851; builds on the layouts of XpUnusedNsPrefix.al). The reporter's shape is cell D2: DefaultNamespace, UseDefaultNamespace = true, xsd and xsi, text elements Response > Status > Severity. Each export: the exact text BC writes. Result (BC 27.5, 28.5 and 29.0 alike, measured on local BC on Linux legs that mirror corpus CI): the unused prefixes are declared on the root element in the order of the Namespaces property, before the root's own attributes and the default xmlns, at every depth, with one or many leaves; no element below the root declares them again. Groups, leaves, text attributes and table elements below a group are written with the same two-space indent per level. See the Expect lines for each cell. This file: the import of nested text elements: ports with Direction Both and Import, documents with and without the default namespace and the declarations (cells B).
// Added cells (BC 27.5, 28.5 and 29.0 alike): K6, K7a, K7b import a port whose prefix carries an element namespace uri: the own export is refused with 'The Element <Status> is expected by Min Occurs value: Once. Element received: <xsd:Status>.' when the uri is the default namespace (K6) and accepted when the prefix is unused (K7a, K7b); the default namespace document is accepted. R1 (reversed order) and R4 (xmlns:xsd bound to another uri) are accepted on B1 and B6; R2 (one of two) and R3 (extra foreign declaration) are accepted on B6 and refused on B1 with 'The Attribute <xmlns> is unexpected.'; R5 (declared on the child) is refused on both with 'The Attribute <xmlns:xsi> is unexpected.'; R6 (plain attribute on the root) is refused on both by the schema. R7 to R9 (prefix spelling of the port namespace) are refused ('cannot be found' for a prefixed root, 'Min Occurs value: Once' for a prefixed child), R10 (child redeclares the default namespace) is accepted, R11 (root in the xsd namespace) is refused by the schema. W1 to W3: another root name is refused with a schema error in the port namespace and with 'The element <Response> cannot be found in the object description.' in no or another namespace.
// BC versions: 27, 28, 29

codeunit 74786 "LT XNS Import Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: Codeunit "LT XNS Helper";
        Observer: Codeunit "Probe Observer";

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
    procedure XNS_B3_Import()
    var
        Log: Codeunit "LT XNS Log";
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS B3", TextEncoding::UTF8));
        Log.Clear();
        Observer.Observe('declarations and default ns import', Helper.TryImport(Xmlport::"LT XNS B3", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response"><Status><Detail><Severity>ok</Severity></Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('declarations and default ns values', Log.Text());
        Log.Clear();
        Observer.Observe('default ns only import', Helper.TryImport(Xmlport::"LT XNS B3", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns="urn:lt:xns:response"><Status><Detail><Severity>ok</Severity></Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('default ns only values', Log.Text());
        Log.Clear();
        Observer.Observe('declarations only import', Helper.TryImport(Xmlport::"LT XNS B3", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><Status><Detail><Severity>ok</Severity></Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('declarations only values', Log.Text());
        Log.Clear();
        Observer.Observe('other default ns import', Helper.TryImport(Xmlport::"LT XNS B3", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:other"><Status><Detail><Severity>ok</Severity></Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('other default ns values', Log.Text());
        Log.Clear();
        Observer.Observe('no namespace import', Helper.TryImport(Xmlport::"LT XNS B3", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response><Status><Detail><Severity>ok</Severity></Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('no namespace values', Log.Text());
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Detail>\r\n      <Severity>ok</Severity>\r\n    </Detail>\r\n  </Status>\r\n</Response>');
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
    procedure XNS_B4_Import()
    var
        Log: Codeunit "LT XNS Log";
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS B4", TextEncoding::UTF8));
        Log.Clear();
        Observer.Observe('declarations and default ns import', Helper.TryImport(Xmlport::"LT XNS B4", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response"><Status><Severity>s1</Severity><Detail>d1</Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('declarations and default ns values', Log.Text());
        Log.Clear();
        Observer.Observe('default ns only import', Helper.TryImport(Xmlport::"LT XNS B4", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns="urn:lt:xns:response"><Status><Severity>s1</Severity><Detail>d1</Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('default ns only values', Log.Text());
        Log.Clear();
        Observer.Observe('declarations only import', Helper.TryImport(Xmlport::"LT XNS B4", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><Status><Severity>s1</Severity><Detail>d1</Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('declarations only values', Log.Text());
        Log.Clear();
        Observer.Observe('other default ns import', Helper.TryImport(Xmlport::"LT XNS B4", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:other"><Status><Severity>s1</Severity><Detail>d1</Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('other default ns values', Log.Text());
        Log.Clear();
        Observer.Observe('no namespace import', Helper.TryImport(Xmlport::"LT XNS B4", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response><Status><Severity>s1</Severity><Detail>d1</Detail></Status></Response>', TextEncoding::UTF8));
        Observer.Observe('no namespace values', Log.Text());
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>\r\n    <Detail>detail</Detail>\r\n  </Status>\r\n</Response>');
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

    // Cells K6 to K7b: import of the own export, the default namespace document and a prefixed document into Direction Both ports whose prefix
    // carries an element namespace uri. Cells R1 to R11: declaration lists and spellings of the namespace in the document (ports B1 and B6).
    // Cells W1 to W3: a root element with another name. See the Expect lines.

    [Test]
    procedure XNS_K6_Import()
    begin
        Obs('own export', Xmlport::"LT XNS K6", Helper.TryExportRaw(Xmlport::"LT XNS K6", TextEncoding::UTF8));
        Obs('default ns only', Xmlport::"LT XNS K6", Head() + '<Response xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Response>');
        Obs('declarations and default ns', Xmlport::"LT XNS K6", Head() + '<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Response>');
        Obs('prefixed elements', Xmlport::"LT XNS K6", Head() + '<xsd:Response xmlns:xsd="urn:lt:xns:response"><xsd:Status><xsd:Severity>ok</xsd:Severity></xsd:Status></xsd:Response>');
        Observer.Expect('own export import', 'error:The Element <Status> is expected by Min Occurs value: Once. Element received: <xsd:Status>.|XmlPortMetadata');
        Observer.Expect('own export values', '');
        Observer.Expect('default ns only import', 'ok');
        Observer.Expect('default ns only values', 'Severity=ok;');
        Observer.Expect('declarations and default ns import', 'ok');
        Observer.Expect('declarations and default ns values', 'Severity=ok;');
        Observer.Expect('prefixed elements import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('prefixed elements values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_K7a_Import()
    begin
        Obs('own export', Xmlport::"LT XNS K7a", Helper.TryExportRaw(Xmlport::"LT XNS K7a", TextEncoding::UTF8));
        Obs('default ns only', Xmlport::"LT XNS K7a", Head() + '<Response xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Response>');
        Obs('declarations and default ns', Xmlport::"LT XNS K7a", Head() + '<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Response>');
        Obs('prefixed elements', Xmlport::"LT XNS K7a", Head() + '<xsd:Response xmlns:xsd="http://www.w3.org/2001/XMLSchema"><xsd:Status><xsd:Severity>ok</xsd:Severity></xsd:Status></xsd:Response>');
        Observer.Expect('own export import', 'ok');
        Observer.Expect('own export values', 'Severity=ok;');
        Observer.Expect('default ns only import', 'ok');
        Observer.Expect('default ns only values', 'Severity=ok;');
        Observer.Expect('declarations and default ns import', 'ok');
        Observer.Expect('declarations and default ns values', 'Severity=ok;');
        Observer.Expect('prefixed elements import', 'error:Imported XML cannot validate with the schema: The ''http://www.w3.org/2001/XMLSchema:Response'' element is not declared.|XmlPortInvalidXml');
        Observer.Expect('prefixed elements values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_K7b_Import()
    begin
        Obs('own export', Xmlport::"LT XNS K7b", Helper.TryExportRaw(Xmlport::"LT XNS K7b", TextEncoding::UTF8));
        Obs('default ns only', Xmlport::"LT XNS K7b", Head() + '<Response xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Response>');
        Obs('declarations and default ns', Xmlport::"LT XNS K7b", Head() + '<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Response>');
        Obs('prefixed elements', Xmlport::"LT XNS K7b", Head() + '<xsd:Response xmlns:xsd="urn:microsoft-dynamics-nav/xmlports/x74581"><xsd:Status><xsd:Severity>ok</xsd:Severity></xsd:Status></xsd:Response>');
        Observer.Expect('own export import', 'ok');
        Observer.Expect('own export values', 'Severity=ok;');
        Observer.Expect('default ns only import', 'ok');
        Observer.Expect('default ns only values', 'Severity=ok;');
        Observer.Expect('declarations and default ns import', 'ok');
        Observer.Expect('declarations and default ns values', 'Severity=ok;');
        Observer.Expect('prefixed elements import', 'error:Imported XML cannot validate with the schema: The ''urn:microsoft-dynamics-nav/xmlports/x74581:Response'' element is not declared.|XmlPortInvalidXml');
        Observer.Expect('prefixed elements values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R1_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<Response xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response"><Status>ok</Status></Response>');
        Obs('B6', Xmlport::"LT XNS B6", Head() + '<Response xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema"><Status><Severity>ok</Severity></Status></Response>');
        Observer.Expect('B1 import', 'ok');
        Observer.Expect('B1 values', 'Status=ok;');
        Observer.Expect('B6 import', 'ok');
        Observer.Expect('B6 values', 'Severity=ok;');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R2_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response"><Status>ok</Status></Response>');
        Obs('B6', Xmlport::"LT XNS B6", Head() + '<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema"><Status><Severity>ok</Severity></Status></Response>');
        Observer.Expect('B1 import', 'error:The Attribute <xmlns> is unexpected.|XmlPortUnexpectedAttribute');
        Observer.Expect('B1 values', '');
        Observer.Expect('B6 import', 'ok');
        Observer.Expect('B6 values', 'Severity=ok;');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R3_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:zz="urn:lt:xns:foreign" xmlns="urn:lt:xns:response"><Status>ok</Status></Response>');
        Obs('B6', Xmlport::"LT XNS B6", Head() + '<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:zz="urn:lt:xns:foreign"><Status><Severity>ok</Severity></Status></Response>');
        Observer.Expect('B1 import', 'error:The Attribute <xmlns> is unexpected.|XmlPortUnexpectedAttribute');
        Observer.Expect('B1 values', '');
        Observer.Expect('B6 import', 'ok');
        Observer.Expect('B6 values', 'Severity=ok;');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R4_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<Response xmlns:xsd="urn:lt:xns:other" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response"><Status>ok</Status></Response>');
        Obs('B6', Xmlport::"LT XNS B6", Head() + '<Response xmlns:xsd="urn:lt:xns:other" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><Status><Severity>ok</Severity></Status></Response>');
        Observer.Expect('B1 import', 'ok');
        Observer.Expect('B1 values', 'Status=ok;');
        Observer.Expect('B6 import', 'ok');
        Observer.Expect('B6 values', 'Severity=ok;');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R5_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<Response xmlns="urn:lt:xns:response"><Status xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">ok</Status></Response>');
        Obs('B6', Xmlport::"LT XNS B6", Head() + '<Response><Status xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><Severity>ok</Severity></Status></Response>');
        Observer.Expect('B1 import', 'error:The Attribute <xmlns:xsi> is unexpected.|XmlPortUnexpectedAttribute');
        Observer.Expect('B1 values', '');
        Observer.Expect('B6 import', 'error:The Attribute <xmlns:xsi> is unexpected.|XmlPortUnexpectedAttribute');
        Observer.Expect('B6 values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R6_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<Response Ver="1" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response"><Status>ok</Status></Response>');
        Obs('B6', Xmlport::"LT XNS B6", Head() + '<Response Ver="1" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><Status><Severity>ok</Severity></Status></Response>');
        Observer.Expect('B1 import', 'error:Imported XML cannot validate with the schema: The ''Ver'' attribute is not declared.|XmlPortInvalidXml');
        Observer.Expect('B1 values', '');
        Observer.Expect('B6 import', 'error:Imported XML cannot validate with the schema: The ''Ver'' attribute is not declared.|XmlPortInvalidXml');
        Observer.Expect('B6 values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R7_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<p:Response xmlns:p="urn:lt:xns:response" xmlns="urn:lt:xns:response"><Status>ok</Status></p:Response>');
        Observer.Expect('B1 import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('B1 values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R7b_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<p:Response xmlns:p="urn:lt:xns:response"><p:Status>ok</p:Status></p:Response>');
        Observer.Expect('B1 import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('B1 values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R7c_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<p:Response xmlns:p="urn:lt:xns:response"><Status>ok</Status></p:Response>');
        Observer.Expect('B1 import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('B1 values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R8_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<Response xmlns="urn:lt:xns:response" xmlns:p="urn:lt:xns:response"><p:Status>ok</p:Status></Response>');
        Observer.Expect('B1 import', 'error:The Element <Status> is expected by Min Occurs value: Once. Element received: <p:Status>.|XmlPortMetadata');
        Observer.Expect('B1 values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R9_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<Response xmlns="urn:lt:xns:response"><p:Status xmlns:p="urn:lt:xns:response">ok</p:Status></Response>');
        Observer.Expect('B1 import', 'error:The Element <Status> is expected by Min Occurs value: Once. Element received: <p:Status>.|XmlPortMetadata');
        Observer.Expect('B1 values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R10_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<Response xmlns="urn:lt:xns:response"><Status xmlns="urn:lt:xns:response">ok</Status></Response>');
        Observer.Expect('B1 import', 'ok');
        Observer.Expect('B1 values', 'Status=ok;');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R11_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<xsd:Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response"><Status>ok</Status></xsd:Response>');
        Observer.Expect('B1 import', 'error:Imported XML cannot validate with the schema: The ''http://www.w3.org/2001/XMLSchema:Response'' element is not declared.|XmlPortInvalidXml');
        Observer.Expect('B1 values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_W1_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<Other xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response"><Status>ok</Status></Other>');
        Observer.Expect('B1 import', 'error:Imported XML cannot validate with the schema: The ''urn:lt:xns:response:Other'' element is not declared.|XmlPortInvalidXml');
        Observer.Expect('B1 values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_W2_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<Other xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><Status>ok</Status></Other>');
        Observer.Expect('B1 import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('B1 values', '');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_W3_Import()
    begin
        Obs('B1', Xmlport::"LT XNS B1", Head() + '<Other xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:other"><Status>ok</Status></Other>');
        Observer.Expect('B1 import', 'error:The element <Response> cannot be found in the object description.|XmlPortElementNotFound');
        Observer.Expect('B1 values', '');
        Observer.Verify();
    end;

    local procedure Head(): Text
    begin
        exit('<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
    end;

    local procedure Obs(Label: Text; PortId: Integer; Content: Text)
    var
        Log: Codeunit "LT XNS Log";
    begin
        Log.Clear();
        Observer.Observe(Label + ' import', Helper.TryImport(PortId, Content, TextEncoding::UTF8));
        Observer.Observe(Label + ' values', Log.Text());
    end;
}
