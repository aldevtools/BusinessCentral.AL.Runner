// Shapes the head refuses and main refuses too (unmeasured: corpus PR 2280 cells K, R, W and O are not written yet): kept in their own codeunit so
// that a refused step does not mark the tests of the served cells.
codeunit 74822 "LT XNS Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: Codeunit "LT XNS Helper";
        Observer: Codeunit "Probe Observer";

    [Test]
    procedure XNS_G2_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS G2", TextEncoding::UTF8));
        Observer.Expect('export', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>\r\n<Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response">\r\n  <Status>\r\n    <Severity>severity</Severity>grp</Status>\r\n</Response>');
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
    procedure XNS_R12_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R12", TextEncoding::UTF8));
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

    [Test]
    procedure XNS_R15_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R15", TextEncoding::UTF8));
        Observer.Expect('export', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R16_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R16", TextEncoding::UTF8));
        Observer.Expect('export', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_R17_Export()
    begin
        Observer.Observe('export', Helper.TryExportRaw(Xmlport::"LT XNS R17", TextEncoding::UTF8));
        Observer.Expect('export', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Doc_B2_Reordered()
    begin
        // a document of a form corpus PR 2280 does not measure (cells R and W): refused, never read
        Observer.Observe('import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Expect('import', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Doc_B2_Partial()
    begin
        // a document of a form corpus PR 2280 does not measure (cells R and W): refused, never read
        Observer.Observe('import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Expect('import', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Doc_B2_Foreign()
    begin
        // a document of a form corpus PR 2280 does not measure (cells R and W): refused, never read
        Observer.Observe('import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:zz="urn:zz" xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Expect('import', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Doc_B2_RootAttribute()
    begin
        // a document of a form corpus PR 2280 does not measure (cells R and W): refused, never read
        Observer.Observe('import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" Ver="1" xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Expect('import', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Doc_B2_PrefixedRoot()
    begin
        // a document of a form corpus PR 2280 does not measure (cells R and W): refused, never read
        Observer.Observe('import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><p:Response xmlns:p="urn:lt:xns:response"><p:Status><p:Severity>ok</p:Severity></p:Status></p:Response>', TextEncoding::UTF8));
        Observer.Expect('import', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Doc_B2_ChildPrefixDeclared()
    begin
        // a document of a form corpus PR 2280 does not measure (cells R and W): refused, never read
        Observer.Observe('import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns="urn:lt:xns:response"><p:Status xmlns:p="urn:lt:xns:response"><Severity>ok</Severity></p:Status></Response>', TextEncoding::UTF8));
        Observer.Expect('import', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Doc_B2_ChildDefaultRedeclared()
    begin
        // a document of a form corpus PR 2280 does not measure (cells R and W): refused, never read
        Observer.Observe('import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns="urn:lt:xns:response"><Status xmlns="urn:lt:xns:response"><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Expect('import', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Doc_B2_OtherRootName()
    begin
        // a document of a form corpus PR 2280 does not measure (cells R and W): refused, never read
        Observer.Observe('import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Other xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:lt:xns:response"><Status><Severity>ok</Severity></Status></Other>', TextEncoding::UTF8));
        Observer.Expect('import', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Doc_B2_OtherRootNameInNone()
    begin
        // a document of a form corpus PR 2280 does not measure (cells R and W): refused, never read
        Observer.Observe('import', Helper.TryImport(Xmlport::"LT XNS B2", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Other><Status><Severity>ok</Severity></Status></Other>', TextEncoding::UTF8));
        Observer.Expect('import', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Doc_B6_Reordered()
    begin
        // a document of a form corpus PR 2280 does not measure (cells R and W): refused, never read
        Observer.Observe('import', Helper.TryImport(Xmlport::"LT XNS B6", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema"><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Expect('import', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Doc_B6_Foreign()
    begin
        // a document of a form corpus PR 2280 does not measure (cells R and W): refused, never read
        Observer.Observe('import', Helper.TryImport(Xmlport::"LT XNS B6", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Response xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:zz="urn:zz"><Status><Severity>ok</Severity></Status></Response>', TextEncoding::UTF8));
        Observer.Expect('import', 'refused');
        Observer.Verify();
    end;

    [Test]
    procedure XNS_Doc_B6_OtherRootNameInNone()
    begin
        // a document of a form corpus PR 2280 does not measure (cells R and W): refused, never read
        Observer.Observe('import', Helper.TryImport(Xmlport::"LT XNS B6", '<?xml version="1.0" encoding="UTF-8" standalone="no"?><Other><Status><Severity>ok</Severity></Status></Other>', TextEncoding::UTF8));
        Observer.Expect('import', 'refused');
        Observer.Verify();
    end;
}
